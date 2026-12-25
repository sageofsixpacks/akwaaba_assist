/// Bounded scope definitions and language constants for Akwaaba Assist.
///
/// Strictly enforces AGENTS.md rules:
/// - Rule 2: Zero Authentication
/// - Rule 3: 6 Ghanaian Public Services x 4 Intents
/// - Rule 4: Languages structured as `Map<String, String>` keyed by ISO 639-3
///   (`eng`, `twi`, with `gaa`, `ewe`, `hau` ready without schema changes)
/// - Rule 6: Privacy & Trust (Official Source URL, Last Verified Date, Disclaimer)
class AppLanguage {
  static const String english = 'eng';
  static const String twi = 'twi';
  static const String ga = 'gaa';
  static const String ewe = 'ewe';
  static const String hausa = 'hau';

  /// Currently active UI switcher languages (Rule 4: manual `eng` and `twi`).
  static const List<String> activeLanguages = [english, twi];

  /// All schema-supported Ghanaian and official languages (Rule 4).
  static const List<String> schemaLanguages = [
    english,
    twi,
    ga,
    ewe,
    hausa,
  ];

  static const Map<String, String> displayNames = {
    english: 'English',
    twi: 'Twi (Akan)',
    ga: 'Ga (Coming Soon)',
    ewe: 'Eʋegbe (Coming Soon)',
    hausa: 'Hausa (Coming Soon)',
  };

  /// Safely resolves a localized text map `Map<String, String>` for [lang],
  /// falling back to `eng` or the first non-empty entry.
  static String resolve(
    Map<String, String> localizedMap,
    String lang, {
    String fallback = '',
  }) {
    final value = localizedMap[lang];
    if (value != null && value.trim().isNotEmpty) {
      return value;
    }
    final engValue = localizedMap[english];
    if (engValue != null && engValue.trim().isNotEmpty) {
      return engValue;
    }
    for (final entry in localizedMap.values) {
      if (entry.trim().isNotEmpty) return entry;
    }
    return fallback;
  }
}

/// Strictly bounded set of 6 Ghanaian public services (AGENTS.md Rule 3).
enum PublicServiceId {
  nhis('nhis'),
  ghanaCard('ghana_card'),
  passport('passport'),
  dvla('dvla'),
  ecg('ecg'),
  ssnit('ssnit');

  final String id;
  const PublicServiceId(this.id);

  static PublicServiceId? fromId(String rawId) {
    final normalized = rawId.trim().toLowerCase();
    for (final value in PublicServiceId.values) {
      if (value.id == normalized) return value;
    }
    return null;
  }
}

/// Strictly bounded set of 4 guidance intents (AGENTS.md Rule 3).
enum GuidanceIntent {
  procedures('procedures'),
  documents('documents'),
  fees('fees'),
  centres('centres');

  final String id;
  const GuidanceIntent(this.id);

  static GuidanceIntent? fromId(String rawId) {
    final normalized = rawId.trim().toLowerCase();
    for (final value in GuidanceIntent.values) {
      if (value.id == normalized) return value;
    }
    return null;
  }

  Map<String, String> get label => switch (this) {
        GuidanceIntent.procedures => const {
            'eng': 'Procedures',
            'twi': 'Ɔkwan a Wɔfa So',
          },
        GuidanceIntent.documents => const {
            'eng': 'Required Documents',
            'twi': 'Nkrataa a Ɛho Hia',
          },
        GuidanceIntent.fees => const {
            'eng': 'Official Fees',
            'twi': 'Aban Sika Tua',
          },
        GuidanceIntent.centres => const {
            'eng': 'Service Centres',
            'twi': 'Adwumayɛbea',
          },
      };

  String localizedLabel(String lang) => AppLanguage.resolve(label, lang);
}
