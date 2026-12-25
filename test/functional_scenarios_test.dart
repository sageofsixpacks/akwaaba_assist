import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:akwaaba_assist/models/app_language.dart';
import 'package:akwaaba_assist/providers/akwaaba_provider.dart';
import 'package:akwaaba_assist/screens/confirmation_gate_screen.dart';
import 'package:akwaaba_assist/screens/service_guidance_screen.dart';
import 'package:akwaaba_assist/services/gemini_voice_intent_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('4. Functional Test Scenarios (Unsupported Fallback, Voice-to-Text Edit, Fee Disclaimers)', () {
    testWidgets('Scenario A: Unsupported question triggers safe fallback banner with unknown badges', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      const unsupportedResult = GeminiVoiceIntentResult(
        transcript: 'How do I book an airline ticket to London?',
        detectedLanguage: 'english',
        serviceId: 'unknown',
        intentCategory: 'unknown',
        confidenceScore: 0.15,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: const ConfirmationGateScreen(
              initialTranscript: 'How do I book an airline ticket to London?',
              initialIntentResult: unsupportedResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unsupported_query_fallback_banner')), findsOneWidget);
      expect(find.textContaining('Unknown'), findsWidgets);
      expect(find.byKey(const Key('confirmation_footer_disclaimer')), findsOneWidget);
    });

    testWidgets('Scenario B: Voice-to-text edit fallback corrects a Twi transcription error and re-runs intent matching', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      // Simulate an initial mis-transcription that landed as unknown
      const misTranscribed = GeminiVoiceIntentResult(
        transcript: 'Mepɛ sɛ mehwɛ adeɛ bi',
        detectedLanguage: 'twi',
        serviceId: 'unknown',
        intentCategory: 'unknown',
        confidenceScore: 0.20,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AkwaabaProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: ConfirmationGateScreen(
              initialTranscript: 'Mepɛ sɛ mehwɛ adeɛ bi',
              initialIntentResult: misTranscribed,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. User taps "Edit request (Type)"
      await tester.tap(find.byKey(const Key('confirmation_edit_request_button')));
      await tester.pumpAndSettle();

      // 2. Pre-filled text box opens; user corrects the Twi text to an ECG query
      final editField = find.byKey(const Key('confirmation_gate_text_field'));
      expect(editField, findsOneWidget);
      await tester.enterText(editField, 'Sɛnea wɔtɔ ECG prepaid kanea wɔ *226# so');
      await tester.pumpAndSettle();

      // 3. User taps "Re-run Intent Matching"
      await tester.tap(find.byKey(const Key('confirmation_rerun_match_button')));
      await tester.pumpAndSettle();

      // 4. Detected service badge updates to ECG and unsupported banner disappears
      expect(find.byKey(const Key('unsupported_query_fallback_banner')), findsNothing);
      expect(find.textContaining('Electricity Company of Ghana'), findsWidgets);

      // 5. User taps "Show guidance" and lands on ServiceGuidanceScreen
      await tester.tap(find.byKey(const Key('confirmation_proceed_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('play_twi_audio_button')), findsOneWidget);
    });

    testWidgets('Scenario C: Unverified/indicative fee disclaimers & offline status banner render on Guidance Detail screen', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);
      provider.setConnectivityOverrideForTesting(false);

      // Verify all 6 services carry indicative/statutory fee disclaimer text in seed data
      for (final sg in provider.serviceGuidances) {
        final feeSummaryEn = sg.fees.summary['eng']!.toLowerCase();
        expect(
          feeSummaryEn.contains('indicative') || feeSummaryEn.contains('statutory'),
          isTrue,
          reason: '${sg.serviceId} fees must carry indicative/statutory disclaimer',
        );
        expect(sg.fees.summary['eng'], contains(sg.officialSourceUrl));
      }

      // Render Passport Fees screen offline and verify all trust/disclaimer UI elements
      final passportService = provider.getServiceById('passport')!;
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: ServiceGuidanceScreen(
              service: passportService,
              initialIntent: GuidanceIntent.fees,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_status_banner')), findsOneWidget);
      expect(find.textContaining('Live voice queries require an internet connection'), findsOneWidget);
      expect(find.byKey(const Key('play_twi_audio_button')), findsOneWidget);
      expect(find.byKey(const Key('guidance_quick_language_toggle')), findsOneWidget);
      expect(find.byKey(const Key('official_source_url_chip')), findsOneWidget);
      expect(find.byKey(const Key('last_verified_date_chip')), findsOneWidget);
      expect(find.byKey(const Key('non_government_disclaimer_text')), findsOneWidget);
    });
  });
}
