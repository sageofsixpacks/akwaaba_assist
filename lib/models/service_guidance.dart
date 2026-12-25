import 'package:flutter/foundation.dart';

import 'app_language.dart';
import 'guidance_entry.dart';
import 'public_service_model.dart';

/// Immutable model representing localized guidance content for one of the
/// 4 bounded intents (`procedures`, `documents`, `fees`, `centres`) of a
/// Ghanaian public service.
///
/// Strictly enforces AGENTS.md:
/// - Rule 3: Bounded to the 4 canonical intents (`procedures`, `documents`,
///   `fees`, `centres`).
/// - Rule 4: All translatable fields stored as `Map<String, String>` or
///   `Map<String, List<String>>` keyed by ISO 639-3 language codes (`eng`,
///   `twi`, extensible to `gaa`, `ewe`, `hau` without schema changes).
/// - Rule 5: Includes short, natural spoken `ttsScript` (`tts_script`) in both
///   `eng` and `twi` (under 50 words each to conserve Khaya AI TTS credits).
@immutable
class IntentContent {
  final String intentId;
  final Map<String, String> title;
  final Map<String, String> summary;
  final Map<String, List<String>> steps;
  final Map<String, String> ttsScript;
  final List<String> keywords;

  IntentContent({
    required this.intentId,
    required Map<String, String> title,
    required Map<String, String> summary,
    required Map<String, List<String>> steps,
    required Map<String, String> ttsScript,
    List<String> keywords = const <String>[],
  })  : title = Map<String, String>.unmodifiable(title),
        summary = Map<String, String>.unmodifiable(summary),
        steps = Map<String, List<String>>.unmodifiable(
          steps.map(
            (key, value) => MapEntry(
              key,
              List<String>.unmodifiable(value),
            ),
          ),
        ),
        ttsScript = Map<String, String>.unmodifiable(ttsScript),
        keywords = List<String>.unmodifiable(keywords);

  String localizedTitle(String lang) => AppLanguage.resolve(title, lang);

  String localizedSummary(String lang) => AppLanguage.resolve(summary, lang);

  String localizedTtsScript(String lang) =>
      AppLanguage.resolve(ttsScript, lang);

  List<String> localizedSteps(String lang) {
    final direct = steps[lang];
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }
    final english = steps[AppLanguage.english];
    if (english != null && english.isNotEmpty) {
      return english;
    }
    for (final list in steps.values) {
      if (list.isNotEmpty) return list;
    }
    return const <String>[];
  }

  factory IntentContent.fromJson(
    Map<String, dynamic> json, {
    String? intentKey,
  }) {
    final resolvedIntentId =
        (json['intent_id'] ?? json['intentId'] ?? json['intent'] ?? intentKey ?? '')
            .toString()
            .trim();
    if (resolvedIntentId.isEmpty) {
      throw const FormatException('IntentContent requires a non-empty intentId.');
    }

    return IntentContent(
      intentId: resolvedIntentId,
      title: _parseLocalizedStringMap(json['title']),
      summary: _parseLocalizedStringMap(json['summary']),
      steps: _parseLocalizedStringListMap(json['steps']),
      ttsScript: _parseLocalizedStringMap(
        json['tts_script'] ?? json['ttsScript'],
      ),
      keywords: (json['keywords'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'intent_id': intentId,
        'title': title,
        'summary': summary,
        'steps': steps,
        'tts_script': ttsScript,
        if (keywords.isNotEmpty) 'keywords': keywords,
      };
}

/// Immutable model representing a bounded Ghanaian public service and its
/// 4 canonical intents (`procedures`, `documents`, `fees`, `centres`).
///
/// Strictly enforces AGENTS.md:
/// - Rule 1 & 6: Carries `officialSourceUrl`, `lastVerifiedDate`, and the
///   bilingual UPSA Student Prototype non-government `disclaimer`.
/// - Rule 3: Bounded to the 6 Ghanaian public services (`nhis`, `ghana_card`,
///   `passport`, `dvla`, `ecg`, `ssnit`) and 4 intents (`procedures`,
///   `documents`, `fees`, `centres`).
/// - Rule 4: Stores all translatable fields as `Map<String, String>` or
///   `Map<String, List<String>>` keyed by ISO 639-3 language codes (`eng`,
///   `twi`, extensible to `gaa`, `ewe`, `hau`).
@immutable
class ServiceGuidance {
  static const List<String> requiredIntentKeys = <String>[
    'procedures',
    'documents',
    'fees',
    'centres',
  ];

  final String serviceId;
  final String code;
  final String iconKey;
  final String colorHex;
  final String? ussdCode;
  final Map<String, String> name;
  final Map<String, String> agency;
  final Map<String, String> shortDescription;
  final String officialSourceUrl;
  final String lastVerifiedDate;
  final Map<String, String> disclaimer;
  final Map<String, IntentContent> intents;

  ServiceGuidance({
    required this.serviceId,
    required this.code,
    required this.iconKey,
    this.colorHex = '#006B3F',
    this.ussdCode,
    required Map<String, String> name,
    required Map<String, String> agency,
    required Map<String, String> shortDescription,
    required this.officialSourceUrl,
    required this.lastVerifiedDate,
    required Map<String, String> disclaimer,
    required Map<String, IntentContent> intents,
  })  : name = Map<String, String>.unmodifiable(name),
        agency = Map<String, String>.unmodifiable(agency),
        shortDescription = Map<String, String>.unmodifiable(shortDescription),
        disclaimer = Map<String, String>.unmodifiable(disclaimer),
        intents = Map<String, IntentContent>.unmodifiable(intents);

  IntentContent get procedures => intents['procedures']!;
  IntentContent get documents => intents['documents']!;
  IntentContent get fees => intents['fees']!;
  IntentContent get centres => intents['centres']!;

  String localizedName(String lang) => AppLanguage.resolve(name, lang);
  String localizedAgency(String lang) => AppLanguage.resolve(agency, lang);
  String localizedShortDescription(String lang) =>
      AppLanguage.resolve(shortDescription, lang);
  String localizedDisclaimer(String lang) =>
      AppLanguage.resolve(disclaimer, lang);

  factory ServiceGuidance.fromJson(Map<String, dynamic> json) {
    final rawServiceId =
        (json['service_id'] ?? json['serviceId'] ?? json['id'] ?? '')
            .toString()
            .trim();
    if (rawServiceId.isEmpty) {
      throw const FormatException('ServiceGuidance requires a non-empty serviceId.');
    }

    final rawIconKey =
        (json['icon_key'] ?? json['iconKey'] ?? json['icon'] ?? 'info_outline')
            .toString()
            .trim();
    final rawOfficialUrl =
        (json['official_source_url'] ?? json['officialSourceUrl'] ?? '')
            .toString()
            .trim();
    final rawVerifiedDate =
        (json['last_verified_date'] ?? json['lastVerifiedDate'] ?? '')
            .toString()
            .trim();

    if (rawOfficialUrl.isEmpty) {
      throw FormatException(
        'ServiceGuidance ($rawServiceId) requires official_source_url.',
      );
    }
    if (rawVerifiedDate.isEmpty) {
      throw FormatException(
        'ServiceGuidance ($rawServiceId) requires last_verified_date.',
      );
    }

    final rawIntents = json['intents'];
    if (rawIntents is! Map) {
      throw FormatException(
        'ServiceGuidance ($rawServiceId) requires an intents map.',
      );
    }

    final parsedIntents = <String, IntentContent>{};
    rawIntents.forEach((key, value) {
      final intentKey = key.toString().trim();
      if (value is Map<String, dynamic>) {
        parsedIntents[intentKey] = IntentContent.fromJson(
          value,
          intentKey: intentKey,
        );
      } else if (value is Map) {
        parsedIntents[intentKey] = IntentContent.fromJson(
          value.map((k, v) => MapEntry(k.toString(), v)),
          intentKey: intentKey,
        );
      }
    });

    for (final requiredKey in requiredIntentKeys) {
      if (!parsedIntents.containsKey(requiredKey)) {
        throw FormatException(
          'ServiceGuidance ($rawServiceId) is missing required intent "$requiredKey".',
        );
      }
    }

    final rawCode = (json['code'] ?? rawServiceId.toUpperCase()).toString().trim();
    final rawColorHex =
        (json['color_hex'] ?? json['colorHex'] ?? '#006B3F').toString().trim();
    final rawUssd = json['ussd_code'] ?? json['ussdCode'];

    return ServiceGuidance(
      serviceId: rawServiceId,
      code: rawCode,
      iconKey: rawIconKey,
      colorHex: rawColorHex,
      ussdCode: rawUssd?.toString(),
      name: _parseLocalizedStringMap(json['name']),
      agency: _parseLocalizedStringMap(json['agency']),
      shortDescription: _parseLocalizedStringMap(
        json['short_description'] ?? json['shortDescription'],
      ),
      officialSourceUrl: rawOfficialUrl,
      lastVerifiedDate: rawVerifiedDate,
      disclaimer: _parseLocalizedStringMap(json['disclaimer']),
      intents: parsedIntents,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'service_id': serviceId,
        'code': code,
        'icon_key': iconKey,
        'color_hex': colorHex,
        'ussd_code': ussdCode,
        'name': name,
        'agency': agency,
        'short_description': shortDescription,
        'official_source_url': officialSourceUrl,
        'last_verified_date': lastVerifiedDate,
        'disclaimer': disclaimer,
        'intents': intents.map(
          (key, value) => MapEntry(key, value.toJson()),
        ),
      };

  /// Parses a decoded JSON root (either a `List` of service objects or a `Map`
  /// containing a `services` list) into an unmodifiable list of [ServiceGuidance].
  static List<ServiceGuidance> listFromJson(dynamic decoded) {
    final List<dynamic> rawList;
    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map && decoded['services'] is List) {
      rawList = decoded['services'] as List<dynamic>;
    } else {
      throw const FormatException(
        'Expected a JSON List of services or a Map containing a "services" List.',
      );
    }
    return List<ServiceGuidance>.unmodifiable(
      rawList.map(
        (item) => ServiceGuidance.fromJson(item as Map<String, dynamic>),
      ),
    );
  }

  /// Converts this [ServiceGuidance] to a [PublicServiceModel] for UI cards.
  PublicServiceModel toPublicServiceModel() {
    return PublicServiceModel(
      id: serviceId,
      code: code,
      icon: iconKey,
      colorHex: colorHex,
      name: name,
      agency: agency,
      shortDescription: shortDescription,
      officialSourceUrl: officialSourceUrl,
      lastVerifiedDate: lastVerifiedDate,
      ussdCode: ussdCode,
    );
  }

  /// Expands the 4 bounded intents into [GuidanceEntry] instances for
  /// backward-compatible repository queries and UI tabs.
  List<GuidanceEntry> toGuidanceEntries() {
    return requiredIntentKeys
        .where(intents.containsKey)
        .map((intentKey) {
          final content = intents[intentKey]!;
          final stepsJoined = content.steps.map(
            (lang, list) => MapEntry(lang, list.join('\n')),
          );
          return GuidanceEntry(
            id: '${serviceId}_$intentKey',
            serviceId: serviceId,
            intent: intentKey,
            title: content.title,
            summary: content.summary,
            stepsText: stepsJoined,
            ttsScript: content.ttsScript,
            keywords: content.keywords,
            officialSourceUrl: officialSourceUrl,
            lastVerifiedDate: lastVerifiedDate,
          );
        })
        .toList(growable: false);
  }
}

Map<String, String> _parseLocalizedStringMap(dynamic raw) {
  if (raw is Map) {
    return raw.map(
      (key, value) => MapEntry(key.toString(), value?.toString().trim() ?? ''),
    );
  }
  return const <String, String>{};
}

Map<String, List<String>> _parseLocalizedStringListMap(dynamic raw) {
  if (raw is Map) {
    final result = <String, List<String>>{};
    raw.forEach((key, value) {
      if (value is List) {
        result[key.toString()] = value
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      } else if (value is String) {
        result[key.toString()] = value
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }
    });
    return result;
  }
  return const <String, List<String>>{};
}
