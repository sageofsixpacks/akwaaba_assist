import 'package:flutter/foundation.dart';

import '../models/app_language.dart';
import 'privacy_sanitizer.dart';

/// Immutable classification result returned by [BoundedIntentClassifier].
///
/// Strictly enforces AGENTS.md Rule 3 (Bounded Scope: 6 Ghanaian public
/// services across 4 canonical intents) and Rule 6 (Privacy scrubbing).
@immutable
class IntentMatch {
  /// Matched service identifier (`nhis`, `ghana_card`, `passport`, `dvla`,
  /// `ecg`, `ssnit`), or empty string `''` when [isSupported] is `false`.
  final String serviceId;

  /// Matched intent identifier (`procedures`, `documents`, `fees`, `centres`).
  /// Defaults to `'procedures'` when no specific intent keyword is present or
  /// when [isSupported] is `false`.
  final String intentId;

  /// Normalized confidence score in the range `[0.0, 1.0]`.
  final double confidence;

  /// `true` if the query maps to one of the 6 bounded Ghanaian public services;
  /// `false` if the query falls outside the bounded domain scope.
  final bool isSupported;

  /// `true` if [PrivacySanitizer] scrubbed an accidental Ghana Card PIN,
  /// passport number, or personal ID from the raw query.
  final bool hadRedactedPersonalIds;

  /// Safe bilingual fallback guidance displayed when [isSupported] is `false`.
  final Map<String, String> fallbackMessage;

  const IntentMatch({
    required this.serviceId,
    required this.intentId,
    required this.confidence,
    required this.isSupported,
    this.hadRedactedPersonalIds = false,
    this.fallbackMessage = defaultFallbackMessage,
  });

  static const Map<String, String> defaultFallbackMessage = <String, String>{
    'eng':
        'Akwaaba Assist only provides verified guidance for 6 Ghanaian public services (NHIS, Ghana Card, Passport, DVLA, ECG, and SSNIT) across 4 topics (Procedures, Documents, Fees, and Centres). Please choose one of the 6 supported services.',
    'twi':
        'Akwaaba Assist de akwankyerɛ ma wɔ Ghana aban dwumadibea 6 pɛ ho (NHIS, Ghana Card, Passport, DVLA, ECG, ne SSNIT) wɔ botaeɛ 4 mu (Ɔkwan, Nkrataa, Sika/Ɛka, ne Adwumayɛbea). Yɛsrɛ wo paw dwumadibea 6 yi mu baako.',
  };

  /// Factory for out-of-scope queries falling outside the 6 bounded services.
  factory IntentMatch.unsupported({
    String fallbackIntentId = 'procedures',
    bool hadRedactedPersonalIds = false,
  }) {
    return IntentMatch(
      serviceId: '',
      intentId: fallbackIntentId,
      confidence: 0.0,
      isSupported: false,
      hadRedactedPersonalIds: hadRedactedPersonalIds,
      fallbackMessage: defaultFallbackMessage,
    );
  }

  String localizedFallbackMessage(String lang) =>
      AppLanguage.resolve(fallbackMessage, lang);
}

/// Deterministic bilingual (English `eng` & Twi `twi`) intent classifier that
/// maps user voice/text queries to the 6 bounded Ghanaian public services
/// (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) and 4 canonical
/// intents (`procedures`, `documents`, `fees`, `centres`).
///
/// Returns `IntentMatch(isSupported: false)` with a safe fallback when a query
/// falls outside the 6 services (AGENTS.md Rule 3).
class BoundedIntentClassifier {
  const BoundedIntentClassifier();

  static const Set<String> supportedServiceIds = <String>{
    'nhis',
    'ghana_card',
    'passport',
    'dvla',
    'ecg',
    'ssnit',
  };

  static const Set<String> supportedIntentIds = <String>{
    'procedures',
    'documents',
    'fees',
    'centres',
  };

  /// Service keyword lexicon covering English and Twi (including diacritic and
  /// non-diacritic Twi spellings such as "ayaresa", "apɔmuden", "akwantu",
  /// "kaa", "kanea", "pɛnsɛn").
  static const Map<String, Map<String, int>> _serviceLexicon =
      <String, Map<String, int>>{
    'nhis': <String, int>{
      'nhis': 6,
      'nhia': 6,
      '*929#': 7,
      '929': 5,
      'mynhis': 6,
      'health insurance': 6,
      'national health': 5,
      'hospital card': 5,
      'ayaresa': 6,
      'ayaresabea': 5,
      'apɔmuden': 6,
      'apomuden': 6,
      'nsiakyibaa': 6,
      'yareɛ': 4,
      'yaree': 4,
      'antenatal': 4,
    },
    'ghana_card': <String, int>{
      'ghana card': 7,
      'ghanacard': 7,
      'nia': 6,
      '*924*200#': 7,
      'national id': 6,
      'national identification': 6,
      'id card': 5,
      'agyiraehyɛdeɛ': 6,
      'agyiraehyedee': 6,
      'ɔman krataa': 6,
      'oman krataa': 6,
      'vouching': 5,
      'vouch': 4,
      'shiashie': 5,
    },
    'passport': <String, int>{
      'passport': 7,
      'biometric passport': 7,
      'mfa': 5,
      'foreign affairs': 5,
      'akwantu': 6,
      'akwantuo': 6,
      'akwanhyia krataa': 7,
      'akwantu krataa': 7,
      'aburokyire': 4,
      'pac': 5,
      '32-page': 5,
      '48-page': 5,
      'guarantor': 4,
    },
    'dvla': <String, int>{
      'dvla': 7,
      'driver': 5,
      'driving': 5,
      'licence': 5,
      'license': 5,
      'roadworthy': 7,
      'roadworthiness': 7,
      'learner': 5,
      'kaa': 5,
      'kaa kanni': 7,
      'kaa sua': 7,
      'vehicle': 5,
      'pvis': 6,
      'eye test': 5,
      'driving school': 5,
    },
    'ecg': <String, int>{
      'ecg': 7,
      '*226#': 7,
      '226': 5,
      'electricity': 6,
      'prepaid': 6,
      'postpaid': 6,
      'powerapp': 7,
      'power app': 6,
      'meter': 5,
      'mita': 6,
      'kanea': 6,
      'stima': 6,
      'anyinam': 6,
      'dumso': 6,
      'dumsor': 6,
      'light bill': 6,
      'purc': 6,
      'wiring certificate': 6,
      'outage': 5,
      'transformer': 5,
    },
    'ssnit': <String, int>{
      'ssnit': 7,
      '*711*9#': 7,
      '711': 5,
      'pension': 6,
      'pensions': 6,
      'pɛnsɛn': 6,
      'pɛnhyɛn': 6,
      'pensen': 6,
      'penhyen': 6,
      'social security': 6,
      'tier 1': 6,
      'tier-1': 6,
      'ahomegyeɛ': 6,
      'ahomegyee': 6,
      'retirement': 5,
      'retire': 5,
      'seed': 5,
      'survivor': 4,
      'beneficiary': 4,
    },
  };

  /// Intent keyword lexicon covering English and Twi (including "sika", "boɔ",
  /// "krataa", "hefa", "sɛn", "ɔkwan", "sɛnea", "adwumayɛbea").
  static const Map<String, Map<String, int>> _intentLexicon =
      <String, Map<String, int>>{
    'fees': <String, int>{
      'fee': 5,
      'fees': 5,
      'cost': 5,
      'price': 5,
      'how much': 6,
      'pay': 4,
      'payment': 4,
      'tariff': 5,
      'tariffs': 5,
      'charge': 4,
      'charges': 4,
      'free': 4,
      'premium': 4,
      'bill': 4,
      'sika': 6,
      'boɔ': 6,
      'boo': 5,
      'sɛn': 5,
      'sen': 4,
      'yɛ sɛn': 6,
      'ye sen': 6,
      'ɛka': 5,
      'eka': 5,
      'tua': 4,
      'kwa': 4,
    },
    'documents': <String, int>{
      'document': 6,
      'documents': 6,
      'requirement': 6,
      'requirements': 6,
      'checklist': 6,
      'what do i need': 5,
      'what to bring': 5,
      'bring': 4,
      'need': 3,
      'birth certificate': 5,
      'police extract': 5,
      'wiring certificate': 5,
      'eye test': 4,
      'guarantor': 4,
      'vouch': 4,
      'vouching': 4,
      'nkrataa': 6,
      'krataa bɛn': 6,
      'krataa ben': 6,
      'krataa': 3,
      'adanseɛ': 5,
      'adansedie': 5,
    },
    'centres': <String, int>{
      'centre': 6,
      'center': 6,
      'centres': 6,
      'centers': 6,
      'office': 6,
      'offices': 6,
      'branch': 6,
      'branches': 6,
      'location': 6,
      'locations': 6,
      'where': 5,
      'near': 4,
      'nearest': 5,
      'address': 5,
      'hours': 5,
      'contact': 4,
      'helpline': 5,
      'station': 5,
      'pac': 5,
      'hefa': 6,
      'ɛhefa': 6,
      'ehefa': 6,
      'baabi': 5,
      'adwumayɛbea': 6,
      'adwumayebea': 6,
      'ridge': 4,
      'shiashie': 4,
      'cantonments': 4,
      'kumasi': 4,
      'accra': 3,
      'tema': 4,
      'tamale': 4,
      'takoradi': 4,
    },
    'procedures': <String, int>{
      'procedure': 6,
      'procedures': 6,
      'how to': 6,
      'how do i': 6,
      'steps': 6,
      'step': 5,
      'apply': 5,
      'application': 5,
      'register': 5,
      'registration': 5,
      'renew': 5,
      'renewal': 5,
      'replace': 5,
      'replacement': 5,
      'link': 5,
      'merge': 5,
      'check': 4,
      'report': 5,
      'buy': 4,
      'claim': 5,
      'process': 5,
      'ɔkwan': 6,
      'okwan': 6,
      'sɛnea': 6,
      'senea': 6,
      'foforɔ': 4,
      'foforo': 4,
      'twerɛ': 4,
      'twere': 4,
      'sesa': 4,
      'kabom': 5,
    },
  };

  /// Classifies a free-form English (`eng`) or Twi (`twi`) query into a
  /// bounded [IntentMatch].
  IntentMatch classify(
    String rawQuery, {
    String languageCode = AppLanguage.english,
  }) {
    final sanitized = PrivacySanitizer.sanitizeQuery(rawQuery);
    final normalized = _normalizeText(sanitized.sanitizedText);

    if (normalized.isEmpty) {
      return IntentMatch.unsupported(
        hadRedactedPersonalIds: sanitized.hadRedactions,
      );
    }

    final tokens = normalized
        .split(RegExp(r'[^a-z0-9ɔɛ*#]+'))
        .where((t) => t.isNotEmpty)
        .toSet();

    // 1. Score all 6 bounded services
    String? bestServiceId;
    int bestServiceScore = 0;

    _serviceLexicon.forEach((serviceId, keywords) {
      int score = 0;
      keywords.forEach((keyword, weight) {
        if (_matchesKeyword(normalized, tokens, keyword)) {
          score += weight;
        }
      });
      if (score > bestServiceScore) {
        bestServiceScore = score;
        bestServiceId = serviceId;
      }
    });

    // 2. Score all 4 bounded intents
    String? bestIntentId;
    int bestIntentScore = 0;

    _intentLexicon.forEach((intentId, keywords) {
      int score = 0;
      keywords.forEach((keyword, weight) {
        if (_matchesKeyword(normalized, tokens, keyword)) {
          score += weight;
        }
      });
      if (score > bestIntentScore) {
        bestIntentScore = score;
        bestIntentId = intentId;
      }
    });

    // 3. If no bounded service matched, return isSupported: false with safe fallback
    if (bestServiceId == null || bestServiceScore <= 0) {
      return IntentMatch.unsupported(
        fallbackIntentId: bestIntentId ?? 'procedures',
        hadRedactedPersonalIds: sanitized.hadRedactions,
      );
    }

    final resolvedIntentId = bestIntentId ?? 'procedures';
    final double confidence = bestIntentId != null
        ? (0.80 + (bestServiceScore + bestIntentScore).clamp(0, 20) * 0.009)
            .clamp(0.80, 0.99)
        : 0.75;

    return IntentMatch(
      serviceId: bestServiceId!,
      intentId: resolvedIntentId,
      confidence: confidence,
      isSupported: true,
      hadRedactedPersonalIds: sanitized.hadRedactions,
    );
  }

  static IntentMatch classifyQuery(
    String rawQuery, {
    String languageCode = AppLanguage.english,
  }) {
    return const BoundedIntentClassifier().classify(
      rawQuery,
      languageCode: languageCode,
    );
  }

  static String _normalizeText(String input) {
    return input.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static bool _matchesKeyword(
    String normalizedQuery,
    Set<String> queryTokens,
    String keyword,
  ) {
    // Multi-word phrase or USSD shortcode match
    if (keyword.contains(' ') ||
        keyword.contains('*') ||
        keyword.contains('#') ||
        keyword.contains('-')) {
      return normalizedQuery.contains(keyword);
    }

    // Exact token match (prevents 3-letter words like "kaa" from matching "aka")
    if (queryTokens.contains(keyword)) {
      return true;
    }

    // Prefix/stem match for words of length >= 5 (e.g. "renewing" matches "renew",
    // "apɔmudenfoɔ" matches "apɔmuden", "ayaresabea" matches "ayaresa")
    if (keyword.length >= 5) {
      for (final token in queryTokens) {
        if (token.startsWith(keyword) || keyword.startsWith(token) && token.length >= 5) {
          return true;
        }
      }
    }

    return false;
  }
}
