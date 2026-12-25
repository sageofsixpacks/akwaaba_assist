import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:akwaaba_assist/main.dart';
import 'package:akwaaba_assist/models/app_language.dart';
import 'package:akwaaba_assist/providers/akwaaba_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Main Navigation Shell & Home Dashboard Widget Tests', () {
    testWidgets('renders 4-tab Bottom Navigation Bar, Home Hero, Popular Services grid, real guidance navigation, and persistent disclaimer', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      await tester.pumpWidget(AkwaabaAssistApp(provider: provider));
      await tester.pumpAndSettle();

      // 1. Verify Top Bar (English/Twi toggle + Online/Offline badge)
      expect(find.byKey(const Key('home_connectivity_badge')), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);

      // 2. Verify Hero section ("How can I help you today?", "Tap to ask", "Type a question...")
      expect(find.text('How can I help you today?'), findsOneWidget);
      expect(find.text('Tap to ask'), findsOneWidget);
      expect(find.byKey(const Key('home_query_text_field')), findsOneWidget);

      // Switch to Twi and verify Twi hero headline
      await provider.setLanguage(AppLanguage.twi);
      await tester.pumpAndSettle();
      expect(find.text('Sɛn na mɛtumi aboa wo nnɛ?'), findsOneWidget);

      await provider.setLanguage(AppLanguage.english);
      await tester.pumpAndSettle();

      // 3. Verify 2-column Popular Services grid for all 6 services
      expect(find.byKey(const Key('popular_services_grid')), findsOneWidget);
      for (final id in ['nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit']) {
        expect(find.byKey(Key('service_card_$id')), findsOneWidget);
      }

      // 4. Verify persistent bottom disclaimer card
      expect(find.byKey(const Key('home_persistent_disclaimer_card')), findsOneWidget);
      expect(
        find.text(
          'Student Prototype: Akwaaba Assist is an academic project. Always verify fees, procedures, and instructions directly with accredited institutional offices.',
        ),
        findsOneWidget,
      );

      // 5. Verify 4-tab Bottom Navigation Bar (Home, Services, Saved, Settings)
      expect(find.byKey(const Key('main_bottom_nav_bar')), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav_tab_services')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('services_directory_tab_view')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_tab_saved')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('saved_offline_tab_view')), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_tab_settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_tab_view')), findsOneWidget);

      // Return to Home tab & tap NHIS card to confirm real curated guidance opens
      await tester.tap(find.byKey(const Key('nav_tab_home')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('service_card_nhis')));
      await tester.tap(find.byKey(const Key('service_card_nhis')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('play_twi_audio_button')), findsOneWidget);
      expect(find.byKey(const Key('guidance_entry_title')), findsOneWidget);
    });
  });
}
