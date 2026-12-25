import 'package:flutter/foundation.dart';

import 'app_language.dart';
import 'service_guidance.dart';

/// Represents the `indicative_fees` object on a Cloud Firestore
/// `service_guidance` document, carrying localized fee guidance and a
/// statutory `verified` boolean.
@immutable
class IndicativeFees {
  final Map<String, String> summary;
  final bool verified;
  final String officialSourceUrl;

  IndicativeFees({
    required Map<String, String> summary,
    required this.verified,
    required this.officialSourceUrl,
  }) : summary = Map<String, String>.unmodifiable(summary);

  String localizedSummary(String lang) => AppLanguage.resolve(summary, lang);

  factory IndicativeFees.fromJson(
    Map<String, dynamic> json, {
    String fallbackSourceUrl = '',
  }) {
    final summaryMap = <String, String>{
      AppLanguage.english:
          (json['summary_en'] ?? json['eng'] ?? json['summary'] ?? '')
              .toString()
              .trim(),
      AppLanguage.twi:
          (json['summary_twi'] ?? json['twi'] ?? '').toString().trim(),
    };
    if (json['summary'] is Map) {
      (json['summary'] as Map).forEach((k, v) {
        summaryMap[k.toString()] = v?.toString().trim() ?? '';
      });
    }

    return IndicativeFees(
      summary: summaryMap,
      verified: json['is_verified'] == true || json['verified'] == true,
      officialSourceUrl:
          (json['official_source_url'] ?? fallbackSourceUrl).toString().trim(),
    );
  }

  bool get isVerified => verified;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'summary_en': summary[AppLanguage.english] ?? '',
        'summary_twi': summary[AppLanguage.twi] ?? '',
        'is_verified': verified,
        'verified': verified,
        'official_source_url': officialSourceUrl,
      };
}

/// Immutable model representing a single document in the Cloud Firestore
/// `service_guidance` collection (linked to `Yahyayakub006@gmail.com`) and
/// cached offline in Hive (`guidance_cache_box`).
///
/// Exact Cloud Firestore schema fields:
/// - `service_id`: `nhis | ghana_card | passport | dvla | ecg | ssnit`
/// - `intent_category`: `procedures | documents | fees | centres`
/// - `title_twi`, `title_en` (also accessible via `Map<String, String> title`)
/// - `steps_twi`, `steps_en` (also accessible via `Map<String, List<String>> steps`)
/// - `documents_twi`, `documents_en` (also accessible via `Map<String, List<String>> documents`)
/// - `indicative_fees`: `{ summary_en, summary_twi, verified: bool, official_source_url }`
/// - `centres`: localized branch/office summary (`List<String>` / `Map<String, List<String>>`)
/// - `official_source_url`: authoritative statutory website URL
/// - `last_verified_date`: ISO-8601 verification date
/// - `audio_twi_asset`: bundled `stable-twi-tts` asset path
///   (`assets/audio/twi/{service_id}_{intent_category}_twi.mp3`)
@immutable
class CuratedGuidanceDocument {
  final String documentId;
  final String serviceId;
  final String intentCategory;
  final Map<String, String> title;
  final Map<String, List<String>> steps;
  final Map<String, List<String>> documents;
  final IndicativeFees indicativeFees;
  final Map<String, List<String>> centres;
  final String officialSourceUrl;
  final String lastVerifiedDate;
  final String audioTwiAsset;

  CuratedGuidanceDocument({
    required this.documentId,
    required this.serviceId,
    required this.intentCategory,
    required Map<String, String> title,
    required Map<String, List<String>> steps,
    required Map<String, List<String>> documents,
    required this.indicativeFees,
    required Map<String, List<String>> centres,
    required this.officialSourceUrl,
    required this.lastVerifiedDate,
    required this.audioTwiAsset,
  })  : title = Map<String, String>.unmodifiable(title),
        steps = Map<String, List<String>>.unmodifiable(
          steps.map((k, v) => MapEntry(k, List<String>.unmodifiable(v))),
        ),
        documents = Map<String, List<String>>.unmodifiable(
          documents.map((k, v) => MapEntry(k, List<String>.unmodifiable(v))),
        ),
        centres = Map<String, List<String>>.unmodifiable(
          centres.map((k, v) => MapEntry(k, List<String>.unmodifiable(v))),
        );

  String get titleEn => title[AppLanguage.english] ?? '';
  String get titleTwi => title[AppLanguage.twi] ?? '';
  List<String> get stepsEn => steps[AppLanguage.english] ?? const <String>[];
  List<String> get stepsTwi => steps[AppLanguage.twi] ?? const <String>[];
  List<String> get documentsEn =>
      documents[AppLanguage.english] ?? const <String>[];
  List<String> get documentsTwi =>
      documents[AppLanguage.twi] ?? const <String>[];
  List<String> get centresEn =>
      centres[AppLanguage.english] ?? const <String>[];
  List<String> get centresTwi => centres[AppLanguage.twi] ?? const <String>[];

  String localizedTitle(String lang) => AppLanguage.resolve(title, lang);

  List<String> localizedSteps(String lang) => _resolveList(steps, lang);
  List<String> localizedDocuments(String lang) => _resolveList(documents, lang);
  List<String> localizedCentres(String lang) => _resolveList(centres, lang);

  static List<String> _resolveList(
    Map<String, List<String>> map,
    String lang,
  ) {
    final direct = map[lang];
    if (direct != null && direct.isNotEmpty) return direct;
    final en = map[AppLanguage.english];
    if (en != null && en.isNotEmpty) return en;
    for (final v in map.values) {
      if (v.isNotEmpty) return v;
    }
    return const <String>[];
  }

  /// Derives a [CuratedGuidanceDocument] from a bundled [ServiceGuidance] and
  /// one of its 4 bounded intents (`procedures`, `documents`, `fees`, `centres`).
  factory CuratedGuidanceDocument.fromServiceGuidance({
    required ServiceGuidance service,
    required String intentCategory,
  }) {
    final intent = service.intents[intentCategory] ?? service.procedures;
    final docIntent = service.documents;
    final feesIntent = service.fees;
    final centresIntent = service.centres;

    return CuratedGuidanceDocument(
      documentId: '${service.serviceId}_$intentCategory',
      serviceId: service.serviceId,
      intentCategory: intentCategory,
      title: intent.title,
      steps: intent.steps,
      documents: docIntent.steps,
      indicativeFees: IndicativeFees(
        summary: feesIntent.summary,
        verified: true,
        officialSourceUrl: service.officialSourceUrl,
      ),
      centres: centresIntent.steps,
      officialSourceUrl: service.officialSourceUrl,
      lastVerifiedDate: service.lastVerifiedDate,
      audioTwiAsset:
          'assets/audio/twi/${service.serviceId}_${intentCategory}_twi.mp3',
    );
  }

  factory CuratedGuidanceDocument.fromJson(Map<String, dynamic> json) {
    final serviceId =
        (json['service_id'] ?? json['serviceId'] ?? '').toString().trim();
    final intentCategory =
        (json['intent_category'] ?? json['intentCategory'] ?? 'procedures')
            .toString()
            .trim();
    final docId = (json['id'] ?? '${serviceId}_$intentCategory').toString().trim();
    final sourceUrl = (json['official_source_url'] ?? '').toString().trim();
    final verifiedDate = (json['last_verified_date'] ?? '').toString().trim();
    final audioAsset = (json['audio_twi_asset'] ??
            'assets/audio/twi/${serviceId}_${intentCategory}_twi.mp3')
        .toString()
        .trim();

    final titleMap = <String, String>{
      AppLanguage.english:
          (json['title_en'] ?? (json['title'] is Map ? json['title']['eng'] : '') ?? '')
              .toString()
              .trim(),
      AppLanguage.twi:
          (json['title_twi'] ?? (json['title'] is Map ? json['title']['twi'] : '') ?? '')
              .toString()
              .trim(),
    };

    final stepsMap = <String, List<String>>{
      AppLanguage.english: _parseStringList(
        json['steps_en'] ?? (json['steps'] is Map ? json['steps']['eng'] : null),
      ),
      AppLanguage.twi: _parseStringList(
        json['steps_twi'] ?? (json['steps'] is Map ? json['steps']['twi'] : null),
      ),
    };

    final docsMap = <String, List<String>>{
      AppLanguage.english: _parseStringList(
        json['documents_en'] ??
            (json['documents'] is Map ? json['documents']['eng'] : null),
      ),
      AppLanguage.twi: _parseStringList(
        json['documents_twi'] ??
            (json['documents'] is Map ? json['documents']['twi'] : null),
      ),
    };

    final rawCentres = json['centres'];
    final centresMap = <String, List<String>>{
      AppLanguage.english: rawCentres is Map
          ? _parseStringList(rawCentres['eng'] ?? rawCentres['en'])
          : _parseStringList(rawCentres),
      AppLanguage.twi: rawCentres is Map
          ? _parseStringList(rawCentres['twi'])
          : _parseStringList(json['centres_twi'] ?? rawCentres),
    };

    final rawFees = json['indicative_fees'];
    final fees = rawFees is Map
        ? IndicativeFees.fromJson(
            rawFees.map((k, v) => MapEntry(k.toString(), v)),
            fallbackSourceUrl: sourceUrl,
          )
        : IndicativeFees(
            summary: const <String, String>{
              'eng': 'Fees are indicative and subject to statutory updates.',
              'twi': 'Sika nhyehyɛeɛ tumi sesa; hwɛ aban wɛbsaet no so.',
            },
            verified: true,
            officialSourceUrl: sourceUrl,
          );

    return CuratedGuidanceDocument(
      documentId: docId,
      serviceId: serviceId,
      intentCategory: intentCategory,
      title: titleMap,
      steps: stepsMap,
      documents: docsMap,
      indicativeFees: fees,
      centres: centresMap,
      officialSourceUrl: sourceUrl,
      lastVerifiedDate: verifiedDate,
      audioTwiAsset: audioAsset,
    );
  }

  /// Serializes to the exact Cloud Firestore `service_guidance` document schema.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'service_id': serviceId,
        'intent_category': intentCategory,
        'title_twi': titleTwi,
        'title_en': titleEn,
        'steps_twi': stepsTwi,
        'steps_en': stepsEn,
        'documents_twi': documentsTwi,
        'documents_en': documentsEn,
        'indicative_fees': indicativeFees.toJson(),
        'centres': <String, List<String>>{
          'eng': centresEn,
          'twi': centresTwi,
        },
        'official_source_url': officialSourceUrl,
        'last_verified_date': lastVerifiedDate,
        'audio_twi_asset': audioTwiAsset,
      };

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw
          .split('\n')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }
}
