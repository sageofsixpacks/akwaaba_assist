import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:akwaaba_assist/main.dart';
import 'package:akwaaba_assist/models/app_language.dart';
import 'package:akwaaba_assist/providers/akwaaba_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Onboarding Flow Widget Tests (WelcomeScreen -> LanguageSelectionScreen -> HomeScreen)', () {
    testWidgets('renders WelcomeScreen wireframes, navigates to LanguageSelectionScreen, selects Twi, and lands on HomeScreen', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues(<String, Object>{});

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      await tester.pumpWidget(
        AkwaabaAssistApp(
          provider: provider,
          showOnboarding: true,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Verify WelcomeScreen elements
      expect(find.text('STUDENT PROTOTYPE • UPSA'), findsOneWidget);
      expect(find.text('Welcome to Akwaaba Assist'), findsOneWidget);
      expect(find.text('Speak'), findsOneWidget);
      expect(find.text('Voice-first in Twi or English'), findsOneWidget);
      expect(find.text('Understand'), findsOneWidget);
      expect(find.text('Plain language without jargon'), findsOneWidget);
      expect(find.text('Find Guidance'), findsOneWidget);
      expect(
        find.text('6 Services: NHIS, Ghana Card, Passport, DVLA, ECG, SSNIT'),
        findsOneWidget,
      );
      expect(find.text('No account needed • 100% Free & Open'), findsOneWidget);

      // Tap "Get started →"
      await tester.tap(find.byKey(const Key('welcome_get_started_button')));
      await tester.pumpAndSettle();

      // 2. Verify LanguageSelectionScreen elements
      expect(find.text("Choose your language / Po w'akasa"), findsOneWidget);
      expect(find.byKey(const Key('language_card_twi')), findsOneWidget);
      expect(find.text('Kasa kyerɛ me wɔ Twi mu'), findsOneWidget);
      expect(find.byKey(const Key('language_card_en')), findsOneWidget);
      expect(find.byKey(const Key('language_preview_twi_button')), findsOneWidget);
      expect(find.byKey(const Key('language_preview_en_button')), findsOneWidget);
      expect(find.text('UPCOMING LANGUAGES'), findsOneWidget);
      expect(find.textContaining('Ga'), findsOneWidget);
      expect(find.textContaining('Ewe'), findsOneWidget);
      expect(find.textContaining('Hausa'), findsOneWidget);
      expect(find.text('Coming later'), findsNWidgets(3));
      expect(
        find.text('You can change your language anytime in Settings without losing anything'),
        findsOneWidget,
      );

      // Preview Twi voice & select Twi
      await tester.tap(find.byKey(const Key('language_preview_twi_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('language_preview_banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('language_card_twi')));
      await tester.pumpAndSettle();

      // Scroll to and tap "Continue →"
      await tester.ensureVisible(find.byKey(const Key('language_continue_button')));
      await tester.tap(find.byKey(const Key('language_continue_button')));
      await tester.pumpAndSettle();

      // 3. Verify navigation to HomeScreen in Twi
      expect(provider.currentLanguage, equals(AppLanguage.twi));
      expect(find.byKey(const Key('service_card_nhis')), findsOneWidget);
    });
  });
}
