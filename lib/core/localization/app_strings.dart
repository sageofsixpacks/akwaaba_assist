import '../../models/app_language.dart';

/// Centralized localization helper (`AppStrings`) rendering all UI labels,
/// buttons, status banners, and disclaimers in Twi (`twi`) or English
/// (`en` / `eng`), structured as `Map<String, String>` so `gaa`, `ewe`, and
/// `hau` can be added without schema changes (AGENTS.md Rule 4).
class AppStrings {
  AppStrings._();

  static const Map<String, Map<String, String>> _strings =
      <String, Map<String, String>>{
    'app_title': {
      'eng': 'Akwaaba Assist',
      'twi': 'Akwaaba Assist',
    },
    'app_subtitle': {
      'eng': 'Ghana Public Services Voice Assistant',
      'twi': 'Ghana Aban Dwumadie Akwankyerɛfoɔ',
    },
    'supported_services_heading': {
      'eng': '6 Supported Public Services',
      'twi': 'Ghana Aban Dwumadibea 6 No',
    },
    'intents_badge': {
      'eng': '4 Intents Each',
      'twi': 'Botaeɛ 4 Biara',
    },
    'tap_to_speak': {
      'eng': 'Tap to Speak Voice Query',
      'twi': 'Mia Ha Kasa (Twi / Borɔfo)',
    },
    'ask_button': {
      'eng': 'Ask',
      'twi': 'Bisa',
    },
    'listening_title': {
      'eng': 'Listening...',
      'twi': 'Retie Wo Nne...',
    },
    'stop_and_submit': {
      'eng': 'Stop & Submit',
      'twi': 'Stop & Submit / Mane',
    },
    'cancel': {
      'eng': 'Cancel',
      'twi': 'Cancel / Gyae',
    },
    'confirmation_title': {
      'eng': 'Is this what you asked?',
      'twi': 'Is this what you asked? / Wei ne deɛ wobisaaɛ?',
    },
    'show_guidance': {
      'eng': 'Show guidance',
      'twi': 'Show guidance / Kyerɛ Akwankyerɛ',
    },
    'edit_request_type': {
      'eng': 'Edit request (Type)',
      'twi': 'Edit request (Type)',
    },
    'try_speaking_again': {
      'eng': 'Try speaking again',
      'twi': 'Try speaking again',
    },
    'rerun_intent_matching': {
      'eng': 'Re-run Intent Matching',
      'twi': 'San Hwehwɛ Botaeɛ (Re-run Intent Match)',
    },
    'play_twi_audio': {
      'eng': 'Play Twi Audio (Offline)',
      'twi': 'Play Twi Audio (Offline)',
    },
    'stop_twi_audio': {
      'eng': 'Stop Twi Audio',
      'twi': 'Gyae Twi Audio (Stop)',
    },
    'switch_to_english': {
      'eng': 'Switch to Twi',
      'twi': 'Switch to English',
    },
    'english_tts': {
      'eng': 'English TTS',
      'twi': 'English TTS',
    },
    'offline_banner_title': {
      'eng': 'Offline Mode — Cached Guidance & Twi Audio Ready',
      'twi': 'Offline Mode — Akwankyerɛ ne Twi Audio Yɛ Adwuma!',
    },
    'offline_banner_body': {
      'eng':
          'You can browse cached guidance and play Twi audio offline. Live voice queries require an internet connection.',
      'twi':
          'Wobɛtumi akenkan akwankyerɛ nyinaa na woatie Twi audio a intanɛt nni so. Live voice nsɛmmisa nko ara na ɛhia intanɛt.',
    },
    'student_prototype_disclaimer': {
      'eng':
          'Student Prototype Disclaimer: Akwaaba Assist is a UPSA student prototype matching curated guidelines only. It is NOT an official Ghana Government app and users must verify final instructions with the official institution.',
      'twi':
          'UPSA Adesua Nhwɛsoɔ Kɔkɔbɔ: Akwaaba Assist yɛ UPSA adesua nhwɛsoɔ a ɛde aban akwankyerɛ a wɔahwehwɛ mu ma nko ara. Ɛnyɛ Ghana Aban app ankasa; hwɛ nsɛm a ɛtwa toɔ wɔ aban dwumadibea no ankasa hɔ.',
    },
  };

  /// Normalizes `'en'` -> `'eng'` and resolves a localized string for [lang].
  static String normalizeLang(String lang) {
    final normalized = lang.trim().toLowerCase();
    if (normalized == 'en' || normalized == 'english') {
      return AppLanguage.english;
    }
    if (normalized == 'twi' || normalized == 'akan') {
      return AppLanguage.twi;
    }
    return normalized;
  }

  /// Looks up a localized string by [key] and [lang] (`twi`, `en`, or `eng`).
  static String of(String key, String lang) {
    final entry = _strings[key];
    if (entry == null) return key;
    return AppLanguage.resolve(entry, normalizeLang(lang));
  }

  static String appTitle(String lang) => of('app_title', lang);
  static String appSubtitle(String lang) => of('app_subtitle', lang);
  static String supportedServicesHeading(String lang) =>
      of('supported_services_heading', lang);
  static String confirmationTitle(String lang) => of('confirmation_title', lang);
  static String showGuidance(String lang) => of('show_guidance', lang);
  static String editRequestType(String lang) => of('edit_request_type', lang);
  static String trySpeakingAgain(String lang) => of('try_speaking_again', lang);
  static String playTwiAudio(String lang) => of('play_twi_audio', lang);
  static String stopAndSubmit(String lang) => of('stop_and_submit', lang);
  static String cancel(String lang) => of('cancel', lang);
  static String offlineBannerTitle(String lang) =>
      of('offline_banner_title', lang);
  static String offlineBannerBody(String lang) =>
      of('offline_banner_body', lang);
  static String studentPrototypeDisclaimer(String lang) =>
      of('student_prototype_disclaimer', lang);
}
