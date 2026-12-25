import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:hive_flutter/hive_flutter.dart';

import '../config/firebase_config.dart';
import '../models/app_language.dart';
import '../models/curated_guidance_document.dart';
import '../models/guidance_entry.dart';
import '../models/public_service_model.dart';
import '../models/query_resolution_result.dart';
import '../models/service_guidance.dart';
import 'intent_classifier.dart';

/// Offline-first repository that initializes Hive (`guidance_cache_box`),
/// seeds all 6 Ghanaian public services (`nhis`, `ghana_card`, `passport`,
/// `dvla`, `ecg`, `ssnit`) across 4 intents (`procedures`, `documents`,
/// `fees`, `centres`) from `assets/data/seed_guidance.json` on first launch,
/// provides synchronous `getAllOffline()` and `getById(String serviceId)`
/// reads from Hive, and optionally syncs updated documents from the Cloud
/// Firestore `services` collection (linked to `Yahyayakub006@gmail.com`).
///
/// Strictly enforces AGENTS.md:
/// - Rule 2: Zero Authentication (reads public guidance only; never collects user data)
/// - Rule 3: Bounded Scope (6 services x 4 intents = 24 canonical guidance entries)
/// - Rule 4: Multilingual `Map<String, String>` / `Map<String, List<String>>` models
/// - Rule 6: Privacy & Trust (preserves `official_source_url`, `last_verified_date`,
///   and non-government disclaimer; scrubs personal IDs via [BoundedIntentClassifier])
class GuidanceRepository {
  static const String seedAssetPath = 'assets/data/seed_guidance.json';
  static const String hiveBoxName = 'guidance_cache_box';
  static const String languagePreferenceKey = '__preferred_language__';
  static const String savedServicesKey = '__saved_service_ids__';

  static const List<String> canonicalServiceOrder = <String>[
    'nhis',
    'ghana_card',
    'passport',
    'dvla',
    'ecg',
    'ssnit',
  ];

  final AssetBundle _assetBundle;
  final BoundedIntentClassifier _classifier;

  Map<String, String> _disclaimer = const <String, String>{
    'eng':
        'UPSA Student Prototype Disclaimer: Akwaaba Assist is an independent UPSA Final-Year academic prototype for public information only. It is NOT an official Ghana Government transaction portal and NEVER collects Ghana Card PINs, passport numbers, or payments.',
    'twi':
        'UPSA Adesua Nhwɛsoɔ Kɔkɔbɔ: Akwaaba Assist yɛ UPSA adesua nhwɛsoɔ a ɛkyerɛ ɔmanfoɔ kwan nko ara. Ɛnyɛ Ghana Aban dwumadibea ankasa, na yɛnnye Ghana Card PIN, Passport nɔma, anaa sika biara.',
  };

  final Map<String, ServiceGuidance> _memoryCache = <String, ServiceGuidance>{};
  final Map<String, CuratedGuidanceDocument> _curatedDocCache =
      <String, CuratedGuidanceDocument>{};
  List<ServiceGuidance> _serviceGuidances = const <ServiceGuidance>[];
  List<PublicServiceModel> _services = const <PublicServiceModel>[];
  List<GuidanceEntry> _entries = const <GuidanceEntry>[];
  String _contentDigest = '';
  bool _initialized = false;

  GuidanceRepository({
    AssetBundle? assetBundle,
    BoundedIntentClassifier? classifier,
  })  : _assetBundle = assetBundle ?? rootBundle,
        _classifier = classifier ?? const BoundedIntentClassifier();

  bool get isInitialized => _initialized;
  String get linkedFirestoreAccount => FirebaseConfig.adminEmail;
  List<ServiceGuidance> get serviceGuidances => _serviceGuidances;
  List<PublicServiceModel> get services => _services;
  List<GuidanceEntry> get entries => _entries;
  String get contentDigest => _contentDigest;

  String localizedDisclaimer(String lang) =>
      AppLanguage.resolve(_disclaimer, lang);

  /// Initializes Hive (`guidance_cache_box`) and seeds it on first launch from
  /// `assets/data/seed_guidance.json` so the app works immediately offline.
  Future<void> initialize({bool enableHiveCache = true}) async {
    final String rawSeedJson;
    if (!enableHiveCache && File(seedAssetPath).existsSync()) {
      rawSeedJson = File(seedAssetPath).readAsStringSync();
    } else {
      rawSeedJson = await _assetBundle.loadString(seedAssetPath);
    }
    final seedGuidances = _parseSeedGuidances(rawSeedJson);

    Box<String>? box;
    if (enableHiveCache) {
      try {
        if (!Hive.isBoxOpen(hiveBoxName)) {
          await Hive.openBox<String>(hiveBoxName);
        }
        if (Hive.isBoxOpen(hiveBoxName)) {
          box = Hive.box<String>(hiveBoxName);
        }
      } catch (_) {
        // Fallback cleanly to in-memory seed data if Hive isn't initialized in unit tests.
      }
    }

    if (box != null) {
      final hasAllServicesInHive = canonicalServiceOrder.every(
        (id) => (box!.get(id) ?? '').trim().isNotEmpty,
      );

      if (!hasAllServicesInHive) {
        // First launch (or incomplete cache): seed Hive from assets/data/seed_guidance.json
        for (final sg in seedGuidances) {
          await box.put(sg.serviceId, jsonEncode(sg.toJson()));
        }
        await box.put('verified_payload', rawSeedJson);
      }

      // Synchronously hydrate from Hive
      final loadedFromHive = <ServiceGuidance>[];
      for (final serviceId in canonicalServiceOrder) {
        final rawServiceJson = box.get(serviceId);
        if (rawServiceJson != null && rawServiceJson.isNotEmpty) {
          try {
            final sg = ServiceGuidance.fromJson(
              jsonDecode(rawServiceJson) as Map<String, dynamic>,
            );
            loadedFromHive.add(sg);
          } catch (_) {}
        }
      }

      if (loadedFromHive.length == canonicalServiceOrder.length) {
        _applyGuidances(loadedFromHive, rawSeedJson);
      } else {
        _applyGuidances(seedGuidances, rawSeedJson);
      }
    } else {
      _applyGuidances(seedGuidances, rawSeedJson);
    }

    _initialized = true;
  }

  /// Synchronously returns all 6 bounded [ServiceGuidance] records from Hive
  /// (`guidance_cache_box`), falling back to the seeded memory mirror when Hive
  /// is not open in headless unit tests.
  List<ServiceGuidance> getAllOffline() {
    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        final results = <ServiceGuidance>[];
        for (final serviceId in canonicalServiceOrder) {
          final raw = box.get(serviceId);
          if (raw != null && raw.isNotEmpty) {
            final decoded = jsonDecode(raw) as Map<String, dynamic>;
            results.add(ServiceGuidance.fromJson(decoded));
          } else if (_memoryCache.containsKey(serviceId)) {
            results.add(_memoryCache[serviceId]!);
          }
        }
        if (results.isNotEmpty) {
          return List<ServiceGuidance>.unmodifiable(results);
        }
      } catch (_) {}
    }
    return _serviceGuidances;
  }

  /// Synchronously reads a single [ServiceGuidance] by its `serviceId`
  /// (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) from Hive
  /// (`guidance_cache_box`). Returns `null` if `serviceId` is outside the 6
  /// bounded services.
  ServiceGuidance? getById(String serviceId) {
    final normalized = serviceId.trim().toLowerCase();
    if (!BoundedIntentClassifier.supportedServiceIds.contains(normalized)) {
      return null;
    }

    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        final raw = box.get(normalized);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as Map<String, dynamic>;
          return ServiceGuidance.fromJson(decoded);
        }
      } catch (_) {}
    }

    return _memoryCache[normalized];
  }

  /// Synchronously retrieves a curated `service_guidance` document for
  /// `(serviceId, intentCategory)` from Hive (`guidance_cache_box`), paired
  /// with its bundled offline `assets/audio/twi/{service_id}_{intent_category}_twi.mp3`.
  CuratedGuidanceDocument? getCuratedDocumentOffline({
    required String serviceId,
    required String intentCategory,
  }) {
    final svc = serviceId.trim().toLowerCase();
    final intent = intentCategory.trim().toLowerCase();
    if (!BoundedIntentClassifier.supportedServiceIds.contains(svc) ||
        !BoundedIntentClassifier.supportedIntentIds.contains(intent)) {
      return null;
    }

    final docId = '${svc}_$intent';
    final hiveKey = 'sg_doc_$docId';

    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        final raw = box.get(hiveKey);
        if (raw != null && raw.isNotEmpty) {
          return CuratedGuidanceDocument.fromJson(
            jsonDecode(raw) as Map<String, dynamic>,
          );
        }
      } catch (_) {}
    }

    return _curatedDocCache[docId];
  }

  /// Synchronously retrieves all 24 curated `service_guidance` documents from
  /// Hive (`guidance_cache_box`).
  List<CuratedGuidanceDocument> getAllCuratedDocumentsOffline() {
    final results = <CuratedGuidanceDocument>[];
    for (final svc in canonicalServiceOrder) {
      for (final intent in ServiceGuidance.requiredIntentKeys) {
        final doc = getCuratedDocumentOffline(
          serviceId: svc,
          intentCategory: intent,
        );
        if (doc != null) results.add(doc);
      }
    }
    return List<CuratedGuidanceDocument>.unmodifiable(results);
  }

  /// Fetches updated documents from the Cloud Firestore `service_guidance`
  /// collection (and `services` collection, linked to `Yahyayakub006@gmail.com`)
  /// when online and updates Hive (`guidance_cache_box`), failing silently
  /// (returning `false`) if Firebase is unconfigured or offline.
  Future<bool> syncFromFirestore({FirebaseFirestore? firestore}) async {
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      bool anyUpdated = false;

      Box<String>? box;
      if (Hive.isBoxOpen(hiveBoxName)) {
        try {
          box = Hive.box<String>(hiveBoxName);
        } catch (_) {}
      }

      // 1. Sync Cloud Firestore `service_guidance` collection (24 curated documents)
      try {
        final curatedSnap = await db
            .collection(FirebaseConfig.serviceGuidanceCollection)
            .get()
            .timeout(const Duration(seconds: 8));
        for (final doc in curatedSnap.docs) {
          try {
            final parsed = CuratedGuidanceDocument.fromJson(<String, dynamic>{
              'id': doc.id,
              ...doc.data(),
            });
            if (BoundedIntentClassifier.supportedServiceIds
                    .contains(parsed.serviceId) &&
                BoundedIntentClassifier.supportedIntentIds
                    .contains(parsed.intentCategory)) {
              final docKey = '${parsed.serviceId}_${parsed.intentCategory}';
              _curatedDocCache[docKey] = parsed;
              anyUpdated = true;
              if (box != null) {
                await box.put('sg_doc_$docKey', jsonEncode(parsed.toJson()));
              }
            }
          } catch (_) {}
        }
      } catch (_) {}

      // 2. Sync Cloud Firestore `services` collection (6 ServiceGuidance documents)
      try {
        final snapshot = await db
            .collection(FirebaseConfig.servicesCollection)
            .get()
            .timeout(const Duration(seconds: 8));

        if (snapshot.docs.isNotEmpty) {
          final updatedById = <String, ServiceGuidance>{
            for (final sg in getAllOffline()) sg.serviceId: sg,
          };
          bool serviceUpdated = false;

          for (final doc in snapshot.docs) {
            final docId = doc.id.trim().toLowerCase();
            if (!BoundedIntentClassifier.supportedServiceIds.contains(docId)) {
              continue;
            }
            try {
              final candidate = ServiceGuidance.fromJson(<String, dynamic>{
                'service_id': docId,
                ...doc.data(),
              });
              updatedById[docId] = candidate;
              serviceUpdated = true;
              anyUpdated = true;
              if (box != null) {
                await box.put(docId, jsonEncode(candidate.toJson()));
              }
            } catch (_) {}
          }

          if (serviceUpdated) {
            final ordered = canonicalServiceOrder
                .where(updatedById.containsKey)
                .map((id) => updatedById[id]!)
                .toList(growable: false);
            final serializedPayload =
                jsonEncode(ordered.map((e) => e.toJson()).toList());
            if (box != null) {
              await box.put('verified_payload', serializedPayload);
            }
            _applyGuidances(ordered, serializedPayload);
          }
        }
      } catch (_) {}

      return anyUpdated;
    } catch (_) {
      // Fail silently when Firebase is unconfigured or device is offline.
      return false;
    }
  }

  /// Backward-compatible alias for [syncFromFirestore].
  Future<bool> trySyncFromFirestore(FirebaseFirestore firestore) =>
      syncFromFirestore(firestore: firestore);

  /// Reads the persisted active language (`eng` or `twi`) from Hive.
  String readPersistedLanguage({String defaultLanguage = AppLanguage.english}) {
    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        final saved = box.get(languagePreferenceKey)?.trim();
        if (saved != null && AppLanguage.activeLanguages.contains(saved)) {
          return saved;
        }
      } catch (_) {}
    }
    return defaultLanguage;
  }

  /// Persists the active language (`eng` or `twi`) in Hive so language
  /// switching never loses state across screen transitions or app restarts.
  Future<void> persistLanguage(String languageCode) async {
    if (!AppLanguage.activeLanguages.contains(languageCode)) return;
    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        await box.put(languagePreferenceKey, languageCode);
      } catch (_) {}
    }
  }

  /// Reads bookmarked/saved service IDs from Hive (`guidance_cache_box`).
  Set<String> readSavedServiceIds() {
    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        final raw = box.get(savedServicesKey);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as List<dynamic>;
          return decoded
              .map((e) => e.toString().trim().toLowerCase())
              .where(BoundedIntentClassifier.supportedServiceIds.contains)
              .toSet();
        }
      } catch (_) {}
    }
    return <String>{'nhis', 'ghana_card'};
  }

  /// Persists bookmarked/saved service IDs in Hive (`guidance_cache_box`).
  Future<void> persistSavedServiceIds(Set<String> serviceIds) async {
    if (Hive.isBoxOpen(hiveBoxName)) {
      try {
        final box = Hive.box<String>(hiveBoxName);
        await box.put(savedServicesKey, jsonEncode(serviceIds.toList()));
      } catch (_) {}
    }
  }

  List<ServiceGuidance> _parseSeedGuidances(String rawJson) {
    final decoded = jsonDecode(rawJson);
    final rawList = ServiceGuidance.listFromJson(decoded);
    return rawList
        .where(
          (sg) =>
              BoundedIntentClassifier.supportedServiceIds.contains(sg.serviceId),
        )
        .toList(growable: false);
  }

  void _applyGuidances(List<ServiceGuidance> guidances, String digestSource) {
    _memoryCache.clear();
    _curatedDocCache.clear();
    for (final sg in guidances) {
      _memoryCache[sg.serviceId] = sg;
      for (final intentKey in ServiceGuidance.requiredIntentKeys) {
        final curated = CuratedGuidanceDocument.fromServiceGuidance(
          service: sg,
          intentCategory: intentKey,
        );
        _curatedDocCache[curated.documentId] = curated;
      }
    }

    _serviceGuidances = List<ServiceGuidance>.unmodifiable(guidances);
    _services = List<PublicServiceModel>.unmodifiable(
      guidances.map((sg) => sg.toPublicServiceModel()),
    );
    _entries = List<GuidanceEntry>.unmodifiable(
      guidances.expand((sg) => sg.toGuidanceEntries()),
    );

    if (guidances.isNotEmpty && guidances.first.disclaimer.isNotEmpty) {
      _disclaimer = guidances.first.disclaimer;
    }
    _contentDigest = sha256.convert(utf8.encode(digestSource)).toString();
  }

  ServiceGuidance? getServiceGuidanceById(String serviceId) =>
      getById(serviceId);

  PublicServiceModel? getServiceById(String serviceId) {
    final normalized = serviceId.trim().toLowerCase();
    for (final service in _services) {
      if (service.id == normalized) return service;
    }
    final sg = getById(normalized);
    return sg?.toPublicServiceModel();
  }

  GuidanceEntry? getGuidance({
    required String serviceId,
    required GuidanceIntent intent,
  }) {
    final normalizedService = serviceId.trim().toLowerCase();
    for (final entry in _entries) {
      if (entry.serviceId == normalizedService && entry.intent == intent.id) {
        return entry;
      }
    }
    return null;
  }

  List<GuidanceEntry> getEntriesForService(String serviceId) {
    final normalizedService = serviceId.trim().toLowerCase();
    return _entries
        .where((e) => e.serviceId == normalizedService)
        .toList(growable: false);
  }

  /// Resolves a free-form voice or text query (in English or Twi) into one of
  /// the 6 bounded Ghanaian services and 4 intents using [BoundedIntentClassifier].
  QueryResolutionResult resolveQuery({
    required String rawQuery,
    required String languageCode,
  }) {
    final match = _classifier.classify(
      rawQuery,
      languageCode: languageCode,
    );

    if (!match.isSupported) {
      final fallbackIntent = GuidanceIntent.fromId(match.intentId);
      return QueryResolutionResult(
        originalQuery: rawQuery,
        normalizedQuery: rawQuery.trim().toLowerCase(),
        languageCode: languageCode,
        matchedIntent: fallbackIntent,
        confidence: match.confidence,
        hadRedactedPersonalIds: match.hadRedactedPersonalIds,
      );
    }

    final service = getServiceById(match.serviceId);
    final effectiveIntent =
        GuidanceIntent.fromId(match.intentId) ?? GuidanceIntent.procedures;
    final entry = getGuidance(
      serviceId: match.serviceId,
      intent: effectiveIntent,
    );

    return QueryResolutionResult(
      originalQuery: rawQuery,
      normalizedQuery: rawQuery.trim().toLowerCase(),
      languageCode: languageCode,
      matchedService: service,
      matchedIntent: effectiveIntent,
      matchedEntry: entry,
      confidence: match.confidence,
      hadRedactedPersonalIds: match.hadRedactedPersonalIds,
    );
  }
}
