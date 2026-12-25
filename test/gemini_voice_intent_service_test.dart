import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:akwaaba_assist/services/gemini_voice_intent_service.dart';

http.Response _mockGeminiJsonEnvelope(Map<String, dynamic> payload) {
  return http.Response.bytes(
    utf8.encode(
      jsonEncode(<String, dynamic>{
        'candidates': <Map<String, dynamic>>[
          <String, dynamic>{
            'content': <String, dynamic>{
              'parts': <Map<String, dynamic>>[
                <String, dynamic>{'text': jsonEncode(payload)},
              ],
            },
          },
        ],
      }),
    ),
    200,
    headers: const <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('2. GeminiVoiceIntentService Unit Tests (Mocked JSON & Out-of-Scope Fallback)', () {
    test('maps valid Twi and English queries across all 6 Ghanaian public services', () async {
      final testCases = <Map<String, dynamic>>[
        {
          'transcript': 'Mepɛ sɛ meyɛ me NHIS krataa foforɔ wɔ *929# so',
          'detected_language': 'twi',
          'service_id': 'nhis',
          'intent_category': 'procedures',
          'confidence_score': 0.96,
        },
        {
          'transcript': 'What documents do I need for first-time Ghana Card registration?',
          'detected_language': 'english',
          'service_id': 'ghana_card',
          'intent_category': 'documents',
          'confidence_score': 0.94,
        },
        {
          'transcript': 'Ghana Passport foforɔ sika boɔ yɛ sɛn?',
          'detected_language': 'twi',
          'service_id': 'passport',
          'intent_category': 'fees',
          'confidence_score': 0.93,
        },
        {
          'transcript': 'Where is the nearest DVLA roadworthy station in Accra?',
          'detected_language': 'english',
          'service_id': 'dvla',
          'intent_category': 'centres',
          'confidence_score': 0.95,
        },
        {
          'transcript': 'Sɛnea wɔtɔ ECG prepaid kanea wɔ *226# so',
          'detected_language': 'twi',
          'service_id': 'ecg',
          'intent_category': 'procedures',
          'confidence_score': 0.92,
        },
        {
          'transcript': 'How do I merge my SSNIT number with Ghana Card on *711*9#?',
          'detected_language': 'english',
          'service_id': 'ssnit',
          'intent_category': 'procedures',
          'confidence_score': 0.97,
        },
      ];

      for (final expected in testCases) {
        final mockClient = MockClient(
          (request) async => _mockGeminiJsonEnvelope(expected),
        );
        final service = GeminiVoiceIntentService(
          httpClient: mockClient,
          overrideGeminiApiKeyForTesting: 'test_gemini_placeholder_key',
        );

        final result = await service.analyzeTextQuery(
          queryText: expected['transcript'] as String,
        );

        expect(result.isSupported, isTrue);
        expect(result.serviceId, equals(expected['service_id']));
        expect(result.intentCategory, equals(expected['intent_category']));
        expect(result.detectedLanguage, equals(expected['detected_language']));
        expect(result.confidenceScore, greaterThanOrEqualTo(0.90));
        expect(
          result.offlineTwiAssetPath,
          equals('assets/audio/twi/${expected['service_id']}_${expected['intent_category']}_twi.mp3'),
        );
      }
    });

    test('out-of-scope queries return unknown service_id and intent_category (no freeform advice)', () async {
      final mockClient = MockClient(
        (_) async => _mockGeminiJsonEnvelope(<String, dynamic>{
          'transcript': 'How do I apply for a Canadian tourist visa?',
          'detected_language': 'english',
          'service_id': 'unknown',
          'intent_category': 'unknown',
          'confidence_score': 0.12,
        }),
      );

      final service = GeminiVoiceIntentService(
        httpClient: mockClient,
        overrideGeminiApiKeyForTesting: 'test_gemini_placeholder_key',
      );

      final result = await service.analyzeTextQuery(
        queryText: 'How do I apply for a Canadian tourist visa?',
      );

      expect(result.isSupported, isFalse);
      expect(result.serviceId, equals('unknown'));
      expect(result.intentCategory, equals('unknown'));
      expect(result.offlineTwiAssetPath, isNull);
    });

    test('clamps low-confidence (< 0.55) or invalid service_id responses to unknown', () {
      final lowConfidence = GeminiVoiceIntentResult.fromJson(<String, dynamic>{
        'transcript': 'Unclear background noise',
        'detected_language': 'twi',
        'service_id': 'nhis',
        'intent_category': 'fees',
        'confidence_score': 0.35,
      });
      expect(lowConfidence.isSupported, isFalse);
      expect(lowConfidence.serviceId, equals('unknown'));
      expect(lowConfidence.intentCategory, equals('unknown'));

      final unsupportedAgency = GeminiVoiceIntentResult.fromJson(<String, dynamic>{
        'transcript': 'GRA tax filing',
        'detected_language': 'english',
        'service_id': 'gra_tax',
        'intent_category': 'fees',
        'confidence_score': 0.91,
      });
      expect(unsupportedAgency.isSupported, isFalse);
      expect(unsupportedAgency.serviceId, equals('unknown'));
      expect(unsupportedAgency.intentCategory, equals('unknown'));
    });

    test('analyzeAudioClip redacts personal IDs and unconditionally deletes temp WAV file in finally block', () async {
      final mockClient = MockClient(
        (_) async => _mockGeminiJsonEnvelope(<String, dynamic>{
          'transcript': 'My Ghana Card PIN is GHA-123456789-4, how do I replace my card?',
          'detected_language': 'english',
          'service_id': 'ghana_card',
          'intent_category': 'procedures',
          'confidence_score': 0.94,
        }),
      );

      final service = GeminiVoiceIntentService(
        httpClient: mockClient,
        overrideGeminiApiKeyForTesting: 'test_gemini_placeholder_key',
      );

      final tempDir = await Directory.systemTemp.createTemp('akwaaba_voice_test_');
      final tempWav = File('${tempDir.path}/temp_recording.wav');
      await tempWav.writeAsBytes(<int>[1, 2, 3, 4, 5, 6]);
      expect(await tempWav.exists(), isTrue);

      final result = await service.analyzeAudioClip(
        audioFile: tempWav,
        preferredLanguageCode: 'eng',
      );

      // Rule 6: Temp WAV MUST be deleted immediately in finally block
      expect(await tempWav.exists(), isFalse);
      // Rule 6: Ghana Card PIN MUST be scrubbed from transcript
      expect(result.hadRedactedPersonalIds, isTrue);
      expect(result.transcript, isNot(contains('GHA-123456789-4')));
      expect(result.transcript, contains('[REDACTED-ID]'));
      expect(result.serviceId, equals('ghana_card'));

      await tempDir.delete(recursive: true);
    });

    test('enforces lightweight local usage counter and free-tier quota guard', () async {
      int networkCalls = 0;
      final mockClient = MockClient((_) async {
        networkCalls++;
        return _mockGeminiJsonEnvelope(<String, dynamic>{
          'transcript': 'NHIS renewal *929#',
          'detected_language': 'english',
          'service_id': 'nhis',
          'intent_category': 'procedures',
          'confidence_score': 0.95,
        });
      });

      final service = GeminiVoiceIntentService(
        httpClient: mockClient,
        overrideGeminiApiKeyForTesting: 'test_gemini_placeholder_key',
        maxSessionApiCalls: 2,
        maxDailyApiCalls: 5,
      );

      expect(service.sessionApiCallCount, equals(0));
      expect(service.isQuotaExceeded, isFalse);

      await service.analyzeTextQuery(queryText: 'NHIS renewal');
      await service.analyzeTextQuery(queryText: 'NHIS renewal');
      expect(service.sessionApiCallCount, equals(2));
      expect(service.isQuotaExceeded, isTrue);
      expect(networkCalls, equals(2));

      // Third text query falls back cleanly to local classifier without calling network
      final fallbackResult = await service.analyzeTextQuery(queryText: 'NHIS renewal *929#');
      expect(networkCalls, equals(2));
      expect(fallbackResult.serviceId, equals('nhis'));
    });
  });
}
