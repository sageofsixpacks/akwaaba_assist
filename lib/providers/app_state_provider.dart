import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../config/firebase_config.dart';
import '../models/app_language.dart';
import '../models/curated_guidance_document.dart';
import '../models/guidance_entry.dart';
import '../models/public_service_model.dart';
import '../models/query_resolution_result.dart';
import '../models/service_guidance.dart';
import '../services/feedback_service.dart';
import '../services/guidance_repository.dart';
import '../services/intent_classifier.dart';

/// Application state provider (`ChangeNotifier` + `connectivity_plus`) managing:
/// 1. Current language (`eng` or `twi`), persisted in Hive (`guidance_cache_box`)
///    so switching never loses state across screens or app restarts (AGENTS.md Rule 4).
/// 2. Live online/offline connectivity status via `connectivity_plus`.
/// 3. Loaded list of 6 bounded [ServiceGuidance] items from Hive (`getAllOffline()`)
///    and manual/automatic refresh & Cloud Firestore synchronization (`services`
///    collection linked to `Yahyayakub006@gmail.com`).
class AppStateProvider extends ChangeNotifier {
  final GuidanceRepository _repository;
  final Connectivity _connectivity;
  final BoundedIntentClassifier _classifier;
  final AnonymousFeedbackService _feedbackService;

  String _currentLanguage = AppLanguage.english;
  bool _isLoading = true;
  bool _isSyncing = false;
  bool _isOnline = true;
  DateTime? _lastSyncedAt;

  List<ServiceGuidance> _serviceGuidances = const <ServiceGuidance>[];
  Set<String> _savedServiceIds = <String>{'nhis', 'ghana_card'};
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  AppStateProvider({
    GuidanceRepository? repository,
    Connectivity? connectivity,
    BoundedIntentClassifier? classifier,
    AnonymousFeedbackService? feedbackService,
  })  : _repository = repository ?? GuidanceRepository(),
        _connectivity = connectivity ?? Connectivity(),
        _classifier = classifier ?? const BoundedIntentClassifier(),
        _feedbackService = feedbackService ?? AnonymousFeedbackService();

  GuidanceRepository get repository => _repository;
  BoundedIntentClassifier get classifier => _classifier;
  AnonymousFeedbackService get feedbackService => _feedbackService;
  int get pendingFeedbackCount =>
      _feedbackService.getQueuedOfflineFeedback().length;

  /// Active ISO 639-3 language code (`eng` or `twi`), persisted in Hive.
  String get currentLanguage => _currentLanguage;
  String get languageCode => _currentLanguage;
  bool get isTwi => _currentLanguage == AppLanguage.twi;

  /// Loading & Firestore sync status flags.
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// Live online/offline connectivity status monitored via `connectivity_plus`.
  bool get isOnline => _isOnline;
  bool get isOffline => !_isOnline;

  /// Linked Cloud Firestore administrator account (`Yahyayakub006@gmail.com`).
  String get linkedFirestoreAccount => FirebaseConfig.adminEmail;

  /// Loaded list of the 6 bounded [ServiceGuidance] items from Hive.
  List<ServiceGuidance> get serviceGuidances => _serviceGuidances;
  List<ServiceGuidance> get items => _serviceGuidances;

  /// Offline bookmarked/saved service IDs persisted in Hive.
  Set<String> get savedServiceIds => Set<String>.unmodifiable(_savedServiceIds);

  bool isServiceSaved(String serviceId) =>
      _savedServiceIds.contains(serviceId.trim().toLowerCase());

  Future<void> toggleSavedService(String serviceId) async {
    final normalized = serviceId.trim().toLowerCase();
    if (!BoundedIntentClassifier.supportedServiceIds.contains(normalized)) {
      return;
    }
    if (_savedServiceIds.contains(normalized)) {
      _savedServiceIds.remove(normalized);
    } else {
      _savedServiceIds.add(normalized);
    }
    await _repository.persistSavedServiceIds(_savedServiceIds);
    notifyListeners();
  }

  /// Derived UI models for service cards and intent tabs.
  List<PublicServiceModel> get services => _repository.services;
  List<GuidanceEntry> get entries => _repository.entries;

  /// Localized UPSA Student Prototype non-government disclaimer.
  String get disclaimer => _repository.localizedDisclaimer(_currentLanguage);

  /// Initializes Hive (`guidance_cache_box`), restores the persisted language
  /// (`eng` or `twi`), loads the 6 [ServiceGuidance] items synchronously from
  /// Hive, starts live connectivity monitoring, and triggers a non-blocking
  /// Cloud Firestore sync if online.
  Future<void> initialize({
    bool enableHiveCache = true,
    bool autoSyncFirestore = false,
    bool? monitorConnectivity,
  }) async {
    _isLoading = true;
    notifyListeners();

    await _repository.initialize(enableHiveCache: enableHiveCache);
    _currentLanguage = _repository.readPersistedLanguage(
      defaultLanguage: AppLanguage.english,
    );
    _savedServiceIds = _repository.readSavedServiceIds();
    _serviceGuidances = _repository.getAllOffline();

    if (monitorConnectivity ?? enableHiveCache) {
      await _initConnectivity();
    }

    if (autoSyncFirestore && _isOnline) {
      await refreshAndSync();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _updateConnectivityStatus(results, triggerSyncOnReconnect: false);
      _connectivitySubscription?.cancel();
      _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
        (event) => _updateConnectivityStatus(
          event,
          triggerSyncOnReconnect: true,
        ),
      );
    } catch (_) {
      _isOnline = true;
    }
  }

  void _updateConnectivityStatus(
    List<ConnectivityResult> results, {
    bool triggerSyncOnReconnect = true,
  }) {
    final online =
        results.isNotEmpty && results.any((r) => r != ConnectivityResult.none);
    final wasOffline = !_isOnline;
    if (_isOnline != online) {
      _isOnline = online;
      notifyListeners();
      if (wasOffline && online && triggerSyncOnReconnect) {
        unawaited(refreshAndSync());
      }
    }
  }

  /// Manually switches active language (`eng` or `twi`) and persists it in Hive
  /// (`guidance_cache_box`) so switching never loses state (AGENTS.md Rule 4).
  Future<void> setLanguage(String languageCode) async {
    final normalized = languageCode.trim().toLowerCase();
    if (!AppLanguage.activeLanguages.contains(normalized)) {
      return;
    }
    final changed = _currentLanguage != normalized;
    _currentLanguage = normalized;
    await _repository.persistLanguage(normalized);
    if (changed) {
      notifyListeners();
    }
  }

  /// Toggles between English (`eng`) and Twi (`twi`) and persists in Hive.
  Future<void> toggleLanguage() {
    return setLanguage(
      _currentLanguage == AppLanguage.english
          ? AppLanguage.twi
          : AppLanguage.english,
    );
  }

  /// Synchronously retrieves a [ServiceGuidance] by ID (`nhis`, `ghana_card`,
  /// `passport`, `dvla`, `ecg`, `ssnit`) from Hive.
  ServiceGuidance? getById(String serviceId) => _repository.getById(serviceId);

  /// Synchronously retrieves a curated `service_guidance` document paired with
  /// its bundled `assets/audio/twi/` offline audio path from Hive.
  CuratedGuidanceDocument? getCuratedDocument({
    required String serviceId,
    required String intentCategory,
  }) =>
      _repository.getCuratedDocumentOffline(
        serviceId: serviceId,
        intentCategory: intentCategory,
      );

  /// Updates online/offline status manually (useful for offline-mode testing).
  void setConnectivityOverrideForTesting(bool online) {
    if (_isOnline != online) {
      _isOnline = online;
      notifyListeners();
    }
  }

  PublicServiceModel? getServiceById(String serviceId) =>
      _repository.getServiceById(serviceId);

  GuidanceEntry? getGuidance({
    required String serviceId,
    required GuidanceIntent intent,
  }) =>
      _repository.getGuidance(serviceId: serviceId, intent: intent);

  /// Classifies a user query into one of the 6 services and 4 intents using
  /// [BoundedIntentClassifier].
  IntentMatch classifyQuery(String rawQuery) {
    return _classifier.classify(
      rawQuery,
      languageCode: _currentLanguage,
    );
  }

  QueryResolutionResult resolveQuery(String queryText) {
    return _repository.resolveQuery(
      rawQuery: queryText,
      languageCode: _currentLanguage,
    );
  }

  /// Submits optional anonymous 1–5 usefulness/clarity feedback to Cloud
  /// Firestore `user_feedback` (or queues locally in Hive if offline).
  /// Strictly collects NO name, phone number, or government IDs.
  Future<FeedbackSubmissionResult> submitAnonymousFeedback({
    required int rating,
    String comment = '',
    String? serviceId,
    FirebaseFirestore? firestore,
  }) async {
    final result = await _feedbackService.submitFeedback(
      rating: rating,
      comment: comment,
      serviceId: serviceId,
      languageCode: _currentLanguage,
      isOnline: _isOnline,
      firestore: firestore,
    );
    notifyListeners();
    return result;
  }

  /// Manual refresh and Cloud Firestore sync action:
  /// - When online, attempts to fetch updated documents from the Cloud Firestore
  ///   `services` collection (linked to `Yahyayakub006@gmail.com`) and update Hive.
  /// - Always refreshes [serviceGuidances] synchronously from Hive via
  ///   `getAllOffline()`, failing silently if Firebase is unconfigured or offline.
  Future<bool> refreshAndSync({FirebaseFirestore? firestore}) async {
    _isSyncing = true;
    notifyListeners();

    bool syncedFromCloud = false;
    try {
      if (_isOnline) {
        syncedFromCloud = await _repository.syncFromFirestore(
          firestore: firestore,
        );
        await _feedbackService.flushQueuedFeedback(firestore: firestore);
        if (syncedFromCloud) {
          _lastSyncedAt = DateTime.now();
        }
      }
      _serviceGuidances = _repository.getAllOffline();
      return syncedFromCloud;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Alias for [refreshAndSync].
  Future<bool> syncFromFirestore({FirebaseFirestore? firestore}) =>
      refreshAndSync(firestore: firestore);

  /// Alias for [refreshAndSync].
  Future<bool> refresh() => refreshAndSync();

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }
}
