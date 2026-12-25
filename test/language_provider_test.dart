import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:akwaaba_assist/core/localization/app_strings.dart';
import 'package:akwaaba_assist/core/theme/app_theme.dart';
import 'package:akwaaba_assist/models/app_language.dart';
import 'package:akwaaba_assist/providers/app_state_provider.dart';
import 'package:akwaaba_assist/providers/language_provider.dart';
import 'package:akwaaba_assist/services/guidance_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('1. LanguageProvider Unit Tests (Bilingual ENG/TWI State Preservation)', () {
    test('defaults to English (eng) and switches manually between Twi (twi) and English', () async {
      final provider = LanguageProvider();
      int notifications = 0;
      provider.addListener(() => notifications++);

      expect(provider.currentLanguage, equals(AppLanguage.english));
      expect(provider.isEnglish, isTrue);
      expect(provider.isTwi, isFalse);

      await provider.setLanguage(AppLanguage.twi);
      expect(provider.currentLanguage, equals(AppLanguage.twi));
      expect(provider.isTwi, isTrue);
      expect(notifications, equals(1));

      // Toggling returns to English
      await provider.toggleLanguage();
      expect(provider.currentLanguage, equals(AppLanguage.english));
      expect(provider.isEnglish, isTrue);
      expect(notifications, equals(2));
    });

    test('switching between Twi and English preserves active service, intent, and draft query state', () async {
      final provider = LanguageProvider();

      provider.updateSessionContext(
        serviceId: 'passport',
        intent: GuidanceIntent.fees,
        draftQuery: 'Ghana Passport sika boɔ yɛ sɛn?',
      );

      // Switch English -> Twi -> English -> Twi and verify zero state loss
      await provider.setLanguage(AppLanguage.twi);
      expect(provider.activeServiceId, equals('passport'));
      expect(provider.activeIntent, equals(GuidanceIntent.fees));
      expect(provider.draftQuery, equals('Ghana Passport sika boɔ yɛ sɛn?'));

      await provider.toggleLanguage();
      expect(provider.currentLanguage, equals(AppLanguage.english));
      expect(provider.activeServiceId, equals('passport'));
      expect(provider.activeIntent, equals(GuidanceIntent.fees));
      expect(provider.draftQuery, equals('Ghana Passport sika boɔ yɛ sɛn?'));
    });

    test('ignores unsupported/unactivated language codes safely without corrupting state', () async {
      final provider = LanguageProvider(initialLanguage: AppLanguage.twi);
      int notifications = 0;
      provider.addListener(() => notifications++);

      // Schema supports gaa/ewe/hau for future expansion, but active toggle is strictly eng/twi
      await provider.setLanguage('gaa');
      await provider.setLanguage('invalid_lang');
      expect(provider.currentLanguage, equals(AppLanguage.twi));
      expect(notifications, equals(0));
    });

    test('AppStateProvider retains all 6 loaded ServiceGuidance items across ENG/TWI toggles', () async {
      final repo = GuidanceRepository();
      final appState = AppStateProvider(repository: repo);
      await appState.initialize(enableHiveCache: false);

      expect(appState.serviceGuidances.length, equals(6));
      expect(appState.currentLanguage, equals(AppLanguage.english));

      await appState.setLanguage(AppLanguage.twi);
      expect(appState.currentLanguage, equals(AppLanguage.twi));
      expect(appState.serviceGuidances.length, equals(6));
      expect(appState.getById('nhis')?.localizedName('twi'), contains('Apɔmuden'));

      await appState.toggleLanguage();
      expect(appState.currentLanguage, equals(AppLanguage.english));
      expect(appState.serviceGuidances.length, equals(6));
      expect(appState.getById('nhis')?.localizedName('eng'), contains('Health Insurance'));
    });

    test('LanguageProvider persists twi/en selection via SharedPreferences and integrates AppStrings & AppTheme', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      final provider = LanguageProvider.showcase(sharedPreferences: prefs);
      expect(provider.currentLanguage, equals(AppLanguage.twi));
      expect(provider.shortLanguageCode, equals('twi'));

      // Toggle to English ('en') and confirm persistence in SharedPreferences
      await provider.setLanguage('en');
      expect(provider.shortLanguageCode, equals('en'));
      expect(prefs.getString(LanguageProvider.prefsKey), equals('en'));

      // Reload into a fresh LanguageProvider instance and confirm persisted choice
      final restored = LanguageProvider.showcase(sharedPreferences: prefs);
      await restored.loadPersistedLanguage();
      expect(restored.shortLanguageCode, equals('en'));

      // Verify centralized AppStrings helper renders both Twi and English labels
      expect(AppStrings.showGuidance('en'), equals('Show guidance'));
      expect(AppStrings.showGuidance('twi'), contains('Kyerɛ Akwankyerɛ'));
      expect(AppStrings.studentPrototypeDisclaimer('en'), contains('UPSA'));
      expect(AppStrings.studentPrototypeDisclaimer('twi'), contains('UPSA'));

      // Verify Accessible Material 3 AppTheme palette
      final theme = AppTheme.lightTheme;
      expect(theme.useMaterial3, isTrue);
      expect(theme.colorScheme.primary, equals(AppTheme.deepTealPrimary));
      expect(theme.colorScheme.secondary, equals(AppTheme.warmGoldAccent));
      expect(theme.colorScheme.surface, equals(AppTheme.creamCardSurface));
    });
  });
}
