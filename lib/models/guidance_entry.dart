import 'app_language.dart';

/// Represents a verified guidance entry for a (Service, Intent) pair.
///
/// Strictly adheres to AGENTS.md:
/// - Rule 3: Bounded to the 6 services (`nhis`, `ghana_card`, `passport`,
///   `dvla`, `ecg`, `ssnit`) and 4 intents (`procedures`, `documents`,
///   `fees`, `centres`).
/// - Rule 4: All text fields structured as `Map<String, String>` so `gaa`,
///   `ewe`, and `hau` can be added without schema changes. Note that `steps`
///   can be serialized either as a newline-joined `Map<String, String>` or
///   parsed from JSON array into `Map<String, String>` plus list accessor.
/// - Rule 6: Carries `officialSourceUrl` and `lastVerifiedDate` for mandatory
///   display on every guidance screen.
class GuidanceEntry {
  final String id;
  final String serviceId;
  final String intent;
  final Map<String, String> title;
  final Map<String, String> summary;

  /// Stored as `Map<String, String>` (newline-delimited steps) to strictly
  /// satisfy Rule 4 (`Map<String, String>`), with a helper `localizedStepsList`
  /// that splits steps cleanly for UI rendering.
  final Map<String, String> stepsText;
  final Map<String, String> ttsScript;
  final List<String> keywords;
  final String officialSourceUrl;
  final String lastVerifiedDate;

  const GuidanceEntry({
    required this.id,
    required this.serviceId,
    required this.intent,
    required this.title,
    required this.summary,
    required this.stepsText,
    this.ttsScript = const {},
    required this.keywords,
    required this.officialSourceUrl,
    required this.lastVerifiedDate,
  });

  String localizedTitle(String lang) => AppLanguage.resolve(title, lang);
  String localizedSummary(String lang) => AppLanguage.resolve(summary, lang);
  String localizedTtsScript(String lang) => AppLanguage.resolve(ttsScript, lang);

  List<String> localizedStepsList(String lang) {
    final raw = AppLanguage.resolve(stepsText, lang);
    if (raw.isEmpty) return const [];
    return raw
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  /// Returns the concise `< 50 words` spoken `tts_script` when available
  /// (saving Khaya AI TTS credits), falling back to a composed summary.
  String buildTtsScript(String lang) {
    final concise = localizedTtsScript(lang).trim();
    if (concise.isNotEmpty) {
      return concise;
    }
    final heading = localizedTitle(lang);
    final intro = localizedSummary(lang);
    final steps = localizedStepsList(lang).join(' ');
    return '$heading. $intro $steps';
  }

  factory GuidanceEntry.fromJson(Map<String, dynamic> json) {
    return GuidanceEntry(
      id: json['id'] as String,
      serviceId: json['service_id'] as String,
      intent: json['intent'] as String,
      title: _parseLocalizedStringMap(json['title']),
      summary: _parseLocalizedStringMap(json['summary']),
      stepsText: _parseLocalizedStepsMap(json['steps']),
      ttsScript: _parseLocalizedStringMap(
        json['tts_script'] ?? json['ttsScript'],
      ),
      keywords: (json['keywords'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false),
      officialSourceUrl: json['official_source_url'] as String,
      lastVerifiedDate: json['last_verified_date'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'service_id': serviceId,
        'intent': intent,
        'title': title,
        'summary': summary,
        'steps': stepsText.map(
          (lang, joined) => MapEntry(
            lang,
            joined
                .split('\n')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList(),
          ),
        ),
        if (ttsScript.isNotEmpty) 'tts_script': ttsScript,
        'keywords': keywords,
        'official_source_url': officialSourceUrl,
        'last_verified_date': lastVerifiedDate,
      };

  static Map<String, String> _parseLocalizedStringMap(dynamic raw) {
    if (raw is Map) {
      return raw.map(
        (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
      );
    }
    return const {};
  }

  static Map<String, String> _parseLocalizedStepsMap(dynamic raw) {
    if (raw is Map) {
      final result = <String, String>{};
      raw.forEach((key, value) {
        if (value is List) {
          result[key.toString()] =
              value.map((e) => e.toString().trim()).join('\n');
        } else if (value is String) {
          result[key.toString()] = value.trim();
        }
      });
      return result;
    }
    return const {};
  }
}
