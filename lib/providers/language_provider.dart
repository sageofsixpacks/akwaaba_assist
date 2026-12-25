import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/localization/app_strings.dart';
import '../models/app_language.dart';
import '../services/guidance_repository.dart';

/// Dedicated language state provider (`ChangeNotifier`) for Akwaaba Assist.
///
/// Strictly enforces AGENTS.md Rule 4:
/// - Manual toggling between `twi` (primary showcase language) and `en` / `eng`
///   (English) without losing app state (`activeServiceId`, `activeIntent`,
///   `draftQuery`).
/// - Persists the user's selected language via `shared_preferences`
///   (`akwaaba_selected_language`) and optional Hive backup.
class LanguageProvider extends ChangeNotifier {
  static const String prefsKey = 'akwaaba_selected_language';

  final GuidanceRepository? _repository;
  final SharedPreferences? _prefsOverride;

  String _currentLanguage;
  String? _activeServiceId;
  GuidanceIntent _activeIntent;
  String _draftQuery;

  LanguageProvider({
    GuidanceRepository? repository,
    SharedPreferences? sharedPreferences,
    String initialLanguage = AppLanguage.english,
    String? activeServiceId,
    GuidanceIntent activeIntent = GuidanceIntent.procedures,
    String draftQuery = '',
  })  : _repository = repository,
        _prefsOverride = sharedPreferences,
        _currentLanguage = _normalizeSupported(initialLanguage) ?? AppLanguage.english,
        _activeServiceId = activeServiceId,
        _activeIntent = activeIntent,
        _draftQuery = draftQuery;

  /// Convenience constructor starting in `twi` (primary showcase language).
  factory LanguageProvider.showcase({
    GuidanceRepository? repository,
    SharedPreferences? sharedPreferences,
  }) {
    return LanguageProvider(
      repository: repository,
      sharedPreferences: sharedPreferences,
      initialLanguage: AppLanguage.twi,
    );
  }

  /// Active ISO 639-3 language code (`'eng'` or `'twi'`).
  String get currentLanguage => _currentLanguage;

  /// Short UI language code (`'twi'` or `'en'`).
  String get shortLanguageCode =>
      _currentLanguage == AppLanguage.twi ? 'twi' : 'en';

  bool get isTwi => _currentLanguage == AppLanguage.twi;
  bool get isEnglish => _currentLanguage == AppLanguage.english;

  /// Preserved navigation/session state that must remain intact when toggling
  /// between Twi and English.
  String? get activeServiceId => _activeServiceId;
  GuidanceIntent get activeIntent => _activeIntent;
  String get draftQuery => _draftQuery;

  /// Convenience localization lookup backed by centralized [AppStrings].
  String tr(String key) => AppStrings.of(key, _currentLanguage);

  /// Loads the persisted language (`twi` or `en`/`eng`) from `shared_preferences`
  /// (falling back to Hive if present).
  Future<void> loadPersistedLanguage() async {
    String? saved;
    try {
      final prefs = _prefsOverride ?? await SharedPreferences.getInstance();
      saved = prefs.getString(prefsKey);
    } catch (_) {
      // Ignore MissingPluginException in pure unit tests without mocked prefs.
    }

    saved ??= _repository?.readPersistedLanguage(
      defaultLanguage: _currentLanguage,
    );

    final normalized = saved != null ? _normalizeSupported(saved) : null;
    if (normalized != null && _currentLanguage != normalized) {
      _currentLanguage = normalized;
      notifyListeners();
    }
  }

  /// Updates the current session context (service, intent, or draft query).
  void updateSessionContext({
    String? serviceId,
    GuidanceIntent? intent,
    String? draftQuery,
  }) {
    bool changed = false;
    if (serviceId != null && _activeServiceId != serviceId) {
      _activeServiceId = serviceId;
      changed = true;
    }
    if (intent != null && _activeIntent != intent) {
      _activeIntent = intent;
      changed = true;
    }
    if (draftQuery != null && _draftQuery != draftQuery) {
      _draftQuery = draftQuery;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// Manually sets the active language (`'twi'`, `'en'`, or `'eng'`) and
  /// persists the choice via `shared_preferences` without resetting app state.
  Future<void> setLanguage(String languageCode) async {
    final normalized = _normalizeSupported(languageCode);
    if (normalized == null) {
      return;
    }
    final changed = _currentLanguage != normalized;
    _currentLanguage = normalized;

    try {
      final prefs = _prefsOverride ?? await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, shortLanguageCode);
    } catch (_) {}

    await _repository?.persistLanguage(normalized);

    if (changed) {
      notifyListeners();
    }
  }

  /// Toggles between Twi (`twi`) and English (`en` / `eng`) while preserving
  /// all app state.
  Future<void> toggleLanguage() {
    return setLanguage(
      _currentLanguage == AppLanguage.twi ? 'en' : 'twi',
    );
  }

  static String? _normalizeSupported(String raw) {
    final cleaned = raw.trim().toLowerCase();
    if (cleaned == 'twi' || cleaned == 'akan') return AppLanguage.twi;
    if (cleaned == 'en' || cleaned == 'eng' || cleaned == 'english') {
      return AppLanguage.english;
    }
    return null;
  }
}
