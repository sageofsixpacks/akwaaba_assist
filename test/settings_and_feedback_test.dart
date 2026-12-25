import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:akwaaba_assist/features/settings/settings_screen.dart';
import 'package:akwaaba_assist/providers/akwaaba_provider.dart';
import 'package:akwaaba_assist/screens/confirmation_gate_screen.dart';
import 'package:akwaaba_assist/services/feedback_service.dart';
import 'package:akwaaba_assist/services/gemini_voice_intent_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsScreen, Safe Fallback Quick-Tap Services & Anonymous Feedback Tests', () {
    test('AnonymousFeedbackService queues offline without PII and scrubs accidental IDs', () async {
      final service = AnonymousFeedbackService();

      final result = await service.submitFeedback(
        rating: 5,
        comment: 'Very clear! My PIN is GHA-123456789-4',
        serviceId: 'nhis',
        languageCode: 'twi',
        isOnline: false,
      );

      expect(result.queuedOffline, isTrue);
      expect(result.entry.rating, equals(5));
      expect(result.entry.comment, isNot(contains('GHA-123456789-4')));
      expect(result.entry.comment, contains('[REDACTED-ID]'));

      final json = result.entry.toJson();
      expect(json.containsKey('name'), isFalse);
      expect(json.containsKey('phone'), isFalse);
      expect(json.containsKey('ghana_card_pin'), isFalse);
      expect(service.getQueuedOfflineFeedback().length, equals(1));
    });

    testWidgets('Safe Fallback UI shows bilingual message & 6 quick-tap service buttons on unknown intent', (WidgetTester tester) async {
      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      const unknownResult = GeminiVoiceIntentResult(
        transcript: 'How do I renew my US visa?',
        detectedLanguage: 'english',
        serviceId: 'unknown',
        intentCategory: 'unknown',
        confidenceScore: 0.1,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: const ConfirmationGateScreen(
              initialTranscript: 'How do I renew my US visa?',
              initialIntentResult: unknownResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('unsupported_query_fallback_banner')), findsOneWidget);
      expect(
        find.textContaining('NHIS, Ghana Card, Passport, DVLA, ECG, and SSNIT'),
        findsOneWidget,
      );

      for (final id in ['nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit']) {
        expect(find.byKey(Key('fallback_quick_service_$id')), findsOneWidget);
      }
    });

    testWidgets('SettingsScreen displays language switcher, offline cache status, Refresh/Sync, About section, and opens Anonymous Feedback dialog', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);
      provider.setConnectivityOverrideForTesting(false);

      await tester.pumpWidget(
        ChangeNotifierProvider<AkwaabaProvider>.value(
          value: provider,
          child: const MaterialApp(
            home: SettingsScreen(showAppBar: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_offline_cache_status')), findsOneWidget);
      expect(find.byKey(const Key('settings_refresh_sync_button')), findsOneWidget);
      expect(find.text('Refresh / Sync Guidance'), findsOneWidget);
      expect(find.byKey(const Key('settings_about_section')), findsOneWidget);
      expect(find.text('About Akwaaba Assist'), findsOneWidget);

      // Open Anonymous Feedback dialog and submit 4-star rating offline
      await tester.ensureVisible(find.byKey(const Key('settings_open_feedback_button')));
      await tester.tap(find.byKey(const Key('settings_open_feedback_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('anonymous_feedback_dialog')), findsOneWidget);
      await tester.tap(find.byKey(const Key('feedback_star_4')));
      await tester.enterText(
        find.byKey(const Key('feedback_comment_field')),
        'Clear Twi guidance!',
      );
      await tester.tap(find.byKey(const Key('feedback_submit_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('feedback_submitted_confirmation')), findsOneWidget);
      expect(provider.pendingFeedbackCount, equals(1));
    });
  });
}
