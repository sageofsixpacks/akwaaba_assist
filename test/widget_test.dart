import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'package:akwaaba_assist/main.dart';
import 'package:akwaaba_assist/models/app_language.dart';
import 'package:akwaaba_assist/models/curated_guidance_document.dart';
import 'package:akwaaba_assist/models/service_guidance.dart';
import 'package:akwaaba_assist/providers/akwaaba_provider.dart';
import 'package:akwaaba_assist/providers/app_state_provider.dart';
import 'package:akwaaba_assist/screens/active_listening_screen.dart';
import 'package:akwaaba_assist/screens/confirmation_gate_screen.dart';
import 'package:akwaaba_assist/screens/service_guidance_screen.dart';
import 'package:akwaaba_assist/services/gemini_voice_intent_service.dart';
import 'package:akwaaba_assist/services/guidance_repository.dart';
import 'package:akwaaba_assist/services/intent_classifier.dart';
import 'package:akwaaba_assist/services/khaya_ai_service.dart';
import 'package:akwaaba_assist/services/privacy_sanitizer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AGENTS.md Non-Negotiable Architecture Rules Verification', () {
    test('Rule 3 & Rule 4: Seed guidance covers exactly 6 services x 4 intents with eng & twi maps', () async {
      final repo = GuidanceRepository();
      await repo.initialize(enableHiveCache: false);

      // 6 Ghanaian public services: NHIS, Ghana Card, Passport Services, DVLA, ECG, SSNIT
      expect(repo.services.length, equals(6));
      final serviceIds = repo.services.map((s) => s.id).toSet();
      expect(
        serviceIds,
        equals({'nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit'}),
      );

      // 4 intents per service = 24 total guidance entries
      expect(repo.entries.length, equals(24));

      for (final service in repo.services) {
        expect(service.name['eng'], isNotEmpty);
        expect(service.name['twi'], isNotEmpty);
        expect(service.officialSourceUrl, startsWith('https://'));
        expect(service.lastVerifiedDate, isNotEmpty);

        for (final intent in GuidanceIntent.values) {
          final entry = repo.getGuidance(
            serviceId: service.id,
            intent: intent,
          );
          expect(
            entry,
            isNotNull,
            reason: 'Missing entry for ${service.id} / ${intent.id}',
          );
          expect(entry!.title['eng'], isNotEmpty);
          expect(entry.title['twi'], isNotEmpty);
          expect(entry.summary['eng'], isNotEmpty);
          expect(entry.summary['twi'], isNotEmpty);
          expect(entry.localizedStepsList('eng').length, greaterThanOrEqualTo(3));
          expect(entry.localizedStepsList('twi').length, greaterThanOrEqualTo(3));
          expect(entry.officialSourceUrl, startsWith('https://'));
          expect(entry.lastVerifiedDate, isNotEmpty);
        }
      }
    });

    test('Rule 5 & Rule 6: KhayaAiService uses https://api.khaya.ai Bearer header, caches TTS MP3s via SHA-256, and deletes temp audio file in finally block', () async {
      String? capturedAuthHeader;
      String? capturedContentType;
      Uri? capturedUri;
      int ttsNetworkCallCount = 0;

      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        capturedAuthHeader = request.headers['Authorization'];
        capturedContentType = request.headers['Content-Type'];

        if (request.url.path == '/asr/v1/transcribe') {
          return http.Response('{"text": "  How do I renew NHIS on *929#?  "}', 200);
        }
        if (request.url.path == '/tts/v1/synthesize') {
          ttsNetworkCallCount++;
          final bodyMap = jsonDecode(request.body) as Map<String, dynamic>;
          expect(bodyMap['format'], equals('mp3'));
          expect(bodyMap['stream'], isFalse);
          expect(bodyMap['speaker_id'], equals('female'));
          return http.Response.bytes([0x49, 0x44, 0x33, 0x04, 0x00], 200);
        }
        if (request.url.path == '/translate/v1/translate') {
          return http.Response.bytes(
            utf8.encode('{"translation": "Sɛnea wɔyɛ NHIS foforɔ"}'),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final tempDir = await Directory.systemTemp.createTemp('akwaaba_test_');
      final khaya = KhayaAiService(
        httpClient: mockClient,
        overrideApiKeyForTesting: 'test_khaya_token_123',
        documentsDirectoryProvider: () async => tempDir,
      );

      // 1. Test transcribeAudio (/asr/v1/transcribe?language=twi) + finally deletion
      final tempAudio = File('${tempDir.path}/sample_voice.wav');
      await tempAudio.writeAsBytes([1, 2, 3, 4]);
      expect(await tempAudio.exists(), isTrue);

      final transcript = await khaya.transcribeAudio(
        audioFile: tempAudio,
        languageCode: 'twi',
      );

      expect(transcript, equals('How do I renew NHIS on *929#?'));
      expect(
        capturedUri.toString(),
        equals('https://api.khaya.ai/asr/v1/transcribe?language=twi'),
      );
      expect(capturedAuthHeader, equals('Bearer test_khaya_token_123'));
      expect(capturedContentType, equals('audio/wav'));

      // Rule 6: Temporary audio file MUST be deleted immediately after ASR transcription
      expect(await tempAudio.exists(), isFalse);

      // 2. Test synthesizeSpeech (/tts/v1/synthesize) with <appDocsDir>/tts_<hash>.mp3 cache
      const sampleText = 'Dial star 9 2 9 hash to renew NHIS.';
      final expectedHash = KhayaAiService.computeTtsCacheHash(
        text: sampleText,
        languageCode: 'eng',
        speakerId: 'female',
      );

      final mp3File1 = await khaya.synthesizeSpeech(
        text: sampleText,
        languageCode: 'eng',
        speakerId: 'female',
      );
      expect(await mp3File1.exists(), isTrue);
      expect(mp3File1.path.endsWith('tts_$expectedHash.mp3'), isTrue);
      expect(ttsNetworkCallCount, equals(1));

      // Second call with identical languageCode|speakerId|text must hit local cache (0 API credits)
      final mp3File2 = await khaya.synthesizeSpeech(
        text: sampleText,
        languageCode: 'eng',
        speakerId: 'female',
      );
      expect(mp3File2.path, equals(mp3File1.path));
      expect(ttsNetworkCallCount, equals(1));

      // 3. Test translateText (/translate/v1/translate)
      final translated = await khaya.translateText(
        text: 'How do I renew NHIS?',
        sourceLanguage: 'eng',
        targetLanguage: 'twi',
      );
      expect(translated, equals('Sɛnea wɔyɛ NHIS foforɔ'));

      // 4. Test KhayaApiException user-friendly error factories (401, 402, 429, timeout, no-internet)
      expect(KhayaApiException.fromHttpResponse(401).statusCode, equals(401));
      expect(KhayaApiException.fromHttpResponse(401).message, contains('401'));
      expect(KhayaApiException.fromHttpResponse(402).statusCode, equals(402));
      expect(KhayaApiException.fromHttpResponse(402).message, contains('402'));
      expect(KhayaApiException.fromHttpResponse(429).statusCode, equals(429));
      expect(KhayaApiException.fromHttpResponse(429).message, contains('429'));
      expect(KhayaApiException.timeout().isTimeout, isTrue);
      expect(KhayaApiException.noInternet().isOffline, isTrue);

      await tempDir.delete(recursive: true);
    });

    test('Rule 6: PrivacySanitizer redacts Ghana Card PINs, Passport numbers, and personal IDs', () {
      final sample =
          'My Ghana Card PIN is GHA-123456789-4 and passport is G1234567, how much is passport renewal?';
      final result = PrivacySanitizer.sanitizeQuery(sample);

      expect(result.hadRedactions, isTrue);
      expect(result.sanitizedText, isNot(contains('GHA-123456789-4')));
      expect(result.sanitizedText, isNot(contains('G1234567')));
      expect(result.sanitizedText, contains('[REDACTED-ID]'));
    });

    testWidgets('Rule 4, 6, 7: UI supports ENG/TWI toggle, routes voice query through Confirmation Gate ("Is this what you asked?"), and renders Trust Disclaimer', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      await tester.pumpWidget(AkwaabaAssistApp(provider: provider));
      await tester.pumpAndSettle();

      // Verify Home Screen shows 6 services and non-government disclaimer
      expect(find.text('Akwaaba Assist'), findsOneWidget);
      expect(find.byKey(const Key('service_card_nhis')), findsOneWidget);
      expect(find.byKey(const Key('service_card_ghana_card')), findsOneWidget);
      expect(find.byKey(const Key('non_government_disclaimer_text')), findsOneWidget);

      // Rule 4: Switch language manually to Twi (`twi`)
      provider.setLanguage(AppLanguage.twi);
      await tester.pumpAndSettle();
      expect(find.textContaining('Ɔman Apɔmuden Nsiakyibaa'), findsOneWidget);

      // Switch back to English (`eng`)
      provider.setLanguage(AppLanguage.english);
      await tester.pumpAndSettle();

      // Rule 7: Trigger a query and confirm it lands on the Confirmation Gate ("Is this what you asked?")
      await tester.enterText(
        find.byKey(const Key('home_query_text_field')),
        'How much is the Ghana Passport fee?',
      );
      await tester.tap(find.byKey(const Key('home_ask_confirm_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmation_gate_title')), findsOneWidget);
      expect(find.text('Is this what you asked?'), findsOneWidget);
      expect(find.byKey(const Key('confirmation_gate_text_field')), findsOneWidget);

      // Proceed from Confirmation Gate to ServiceGuidanceScreen
      await tester.tap(find.byKey(const Key('confirmation_proceed_button')));
      await tester.pumpAndSettle();

      // Rule 6: Verify official_source_url, last_verified_date, and disclaimer on Guidance Screen
      expect(find.byKey(const Key('official_source_url_chip')), findsOneWidget);
      expect(find.byKey(const Key('last_verified_date_chip')), findsOneWidget);
      expect(find.byKey(const Key('non_government_disclaimer_text')), findsOneWidget);
    });

    test('Step 2 SAD Documentation Suite: Syntax, Mermaid blocks, tables, and requirements verification', () async {
      final sadFile = File('docs/SAD_Documentation.md');
      final csrFile = File('docs/Content_Source_Register.md');
      final apiFile = File('docs/API_and_Config_Inventory.md');

      expect(await sadFile.exists(), isTrue, reason: 'docs/SAD_Documentation.md must exist');
      expect(await csrFile.exists(), isTrue, reason: 'docs/Content_Source_Register.md must exist');
      expect(await apiFile.exists(), isTrue, reason: 'docs/API_and_Config_Inventory.md must exist');

      final sadContent = await sadFile.readAsString();
      final csrContent = await csrFile.readAsString();
      final apiContent = await apiFile.readAsString();

      // 1. Check FR-01..FR-08 and NFR-01..NFR-04 in SAD_Documentation.md
      for (final reqId in [
        'FR-01', 'FR-02', 'FR-03', 'FR-04', 'FR-05', 'FR-06', 'FR-07', 'FR-08',
        'NFR-01', 'NFR-02', 'NFR-03', 'NFR-04',
      ]) {
        expect(sadContent, contains(reqId), reason: 'Missing $reqId in SAD_Documentation.md');
      }

      // 2. Check all Mermaid blocks in SAD_Documentation.md
      final mermaidRegex = RegExp(r'```mermaid\r?\n([\s\S]*?)```');
      final mermaidMatches = mermaidRegex.allMatches(sadContent).toList();
      // 8 Mermaid blocks: Architecture, Use Case, DFD L0, DFD L1, Sequence, ER, Gantt, Pie
      expect(mermaidMatches.length, greaterThanOrEqualTo(8));

      // Verify required diagram types & entities
      expect(sadContent, contains('sequenceDiagram'));
      expect(sadContent, contains('erDiagram'));
      expect(sadContent, contains('SERVICE_DOCUMENT'));
      expect(sadContent, contains('INTENT_GUIDANCE'));
      expect(sadContent, contains('SERVICE_CENTRE'));
      expect(sadContent, contains('gantt'));
      expect(sadContent, contains('W6'));
      expect(sadContent, contains('W12'));
      expect(sadContent, contains('W15'));
      expect(sadContent, contains('W16'));
      expect(sadContent, contains('pie showData'));
      for (final budgetVal in ['2,645', '480', '470', '400', '295', '235', '180', '175']) {
        expect(sadContent, contains(budgetVal));
      }

      // 3. Check Content_Source_Register.md for all 6 institutions & checkboxes
      for (final url in [
        'https://www.nhis.gov.gh',
        'https://nia.gov.gh',
        'https://passport.mfa.gov.gh',
        'https://www.dvla.gov.gh',
        'https://www.ecg.com.gh',
        'https://www.ssnit.org.gh',
      ]) {
        expect(csrContent, contains(url));
      }
      expect(csrContent, contains('[x] Verified'));
      expect(csrContent, contains('last_verified_date'));

      // 4. Check API_and_Config_Inventory.md for Khaya AI endpoints, Firestore collections, Android permissions
      for (final item in [
        'https://api.khaya.ai',
        '/v1/asr',
        '/v1/translate',
        '/v1/tts',
        'String.fromEnvironment(\'KHAYA_API_KEY\')',
        'guidance_entries',
        'service_centres',
        'android.permission.INTERNET',
        'android.permission.ACCESS_NETWORK_STATE',
        'android.permission.RECORD_AUDIO',
      ]) {
        expect(apiContent, contains(item));
      }

      // 5. Verify all Markdown tables in all 3 files have consistent column counts per table
      for (final entry in {
        'SAD_Documentation.md': sadContent,
        'Content_Source_Register.md': csrContent,
        'API_and_Config_Inventory.md': apiContent,
      }.entries) {
        final lines = entry.value.split(RegExp(r'\r?\n'));
        int? expectedCols;
        bool inCodeFence = false;
        for (int i = 0; i < lines.length; i++) {
          final line = lines[i].trim();
          if (line.startsWith('```')) {
            inCodeFence = !inCodeFence;
            continue;
          }
          if (inCodeFence) continue;
          if (line.startsWith('|') && line.endsWith('|')) {
            final cols = line.split('|').length - 2;
            if (expectedCols == null) {
              expectedCols = cols;
            } else {
              expect(
                cols,
                equals(expectedCols),
                reason: 'Table column mismatch in ${entry.key} at line ${i + 1}: $line',
              );
            }
          } else {
            expectedCols = null;
          }
        }
      }
    });

    test('Step 3 ServiceGuidance & IntentContent: seed_guidance.json parses cleanly against ServiceGuidance.fromJson with <50 word tts_script', () async {
      final seedFile = File('assets/data/seed_guidance.json');
      expect(await seedFile.exists(), isTrue);

      final rawJson = await seedFile.readAsString();
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      expect(decoded.length, equals(6));

      final services = decoded
          .map((item) => ServiceGuidance.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);

      expect(
        services.map((s) => s.serviceId).toSet(),
        equals({'nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit'}),
      );

      for (final sg in services) {
        expect(sg.iconKey, isNotEmpty);
        expect(sg.officialSourceUrl, startsWith('https://'));
        expect(sg.lastVerifiedDate, isNotEmpty);
        expect(sg.disclaimer['eng'], contains('UPSA'));
        expect(sg.disclaimer['twi'], contains('UPSA'));

        // Verify round-trip serialization (toJson -> ServiceGuidance.fromJson)
        final roundTrip = ServiceGuidance.fromJson(sg.toJson());
        expect(roundTrip.serviceId, equals(sg.serviceId));
        expect(roundTrip.intents.keys.toSet(),
            equals({'procedures', 'documents', 'fees', 'centres'}));

        for (final intentKey in ServiceGuidance.requiredIntentKeys) {
          final intent = sg.intents[intentKey];
          expect(intent, isNotNull,
              reason: 'Missing $intentKey for ${sg.serviceId}');
          expect(intent!.title['eng'], isNotEmpty);
          expect(intent.title['twi'], isNotEmpty);
          expect(intent.summary['eng'], isNotEmpty);
          expect(intent.summary['twi'], isNotEmpty);
          expect(intent.steps['eng'], isNotEmpty);
          expect(intent.steps['twi'], isNotEmpty);

          final engTts = intent.ttsScript['eng'] ?? '';
          final twiTts = intent.ttsScript['twi'] ?? '';
          expect(engTts, isNotEmpty);
          expect(twiTts, isNotEmpty);

          final engWordCount =
              engTts.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
          final twiWordCount =
              twiTts.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

          expect(
            engWordCount,
            lessThan(50),
            reason: '${sg.serviceId}.$intentKey eng tts_script has $engWordCount words (>= 50)',
          );
          expect(
            twiWordCount,
            lessThan(50),
            reason: '${sg.serviceId}.$intentKey twi tts_script has $twiWordCount words (>= 50)',
          );
        }

        // Verify fees intent clearly states fees are indicative/subject to statutory updates
        final feesSummaryEng = sg.fees.summary['eng']!.toLowerCase();
        expect(
          feesSummaryEng.contains('statutory') ||
              feesSummaryEng.contains('indicative'),
          isTrue,
          reason: '${sg.serviceId}.fees summary must note statutory/indicative updates',
        );
        expect(
          sg.fees.summary['eng'],
          contains(sg.officialSourceUrl),
          reason: '${sg.serviceId}.fees must direct users to official_source_url',
        );
      }
    });

    test('BoundedIntentClassifier, GuidanceRepository (Hive + Firestore sync), and AppStateProvider verification', () async {
      const classifier = BoundedIntentClassifier();

      // Verify Twi keyword phrases: "ayaresa", "apɔmuden", "akwantu", "kaa", "kanea", "pɛnsɛn", "sika", "boɔ", "krataa", "hefa", "sɛn"
      final nhisMatch = classifier.classify('Mepɛ ayaresa ne apɔmuden nsiakyibaa sika boɔ yɛ sɛn?');
      expect(nhisMatch.isSupported, isTrue);
      expect(nhisMatch.serviceId, equals('nhis'));
      expect(nhisMatch.intentId, equals('fees'));

      final passportMatch = classifier.classify('Nkrataa ne krataa bɛn na ehia ma akwantu passport?');
      expect(passportMatch.isSupported, isTrue);
      expect(passportMatch.serviceId, equals('passport'));
      expect(passportMatch.intentId, equals('documents'));

      final dvlaMatch = classifier.classify('Hefa na menya kaa kanni adwumayɛbea?');
      expect(dvlaMatch.isSupported, isTrue);
      expect(dvlaMatch.serviceId, equals('dvla'));
      expect(dvlaMatch.intentId, equals('centres'));

      final ecgMatch = classifier.classify('Sɛnea wɔtɔ kanea stima wɔ *226# so');
      expect(ecgMatch.isSupported, isTrue);
      expect(ecgMatch.serviceId, equals('ecg'));
      expect(ecgMatch.intentId, equals('procedures'));

      final ssnitMatch = classifier.classify('Me pɛnsɛn sika ne SSNIT *711*9#');
      expect(ssnitMatch.isSupported, isTrue);
      expect(ssnitMatch.serviceId, equals('ssnit'));

      final ghanaCardMatch = classifier.classify('Ghana Card agyiraehyɛdeɛ hefa na wɔyɛ?');
      expect(ghanaCardMatch.isSupported, isTrue);
      expect(ghanaCardMatch.serviceId, equals('ghana_card'));
      expect(ghanaCardMatch.intentId, equals('centres'));

      // Out-of-scope query must return isSupported: false with safe fallback
      final unsupportedMatch = classifier.classify('How do I book an international flight to London?');
      expect(unsupportedMatch.isSupported, isFalse);
      expect(unsupportedMatch.confidence, equals(0.0));
      expect(unsupportedMatch.localizedFallbackMessage('eng'), contains('6 Ghanaian public services'));
      expect(unsupportedMatch.localizedFallbackMessage('twi'), contains('6'));

      // Verify GuidanceRepository synchronous getAllOffline(), getById(), and silent syncFromFirestore()
      final repo = GuidanceRepository();
      expect(GuidanceRepository.hiveBoxName, equals('guidance_cache_box'));
      expect(repo.linkedFirestoreAccount, equals('Yahyayakub006@gmail.com'));
      await repo.initialize(enableHiveCache: false);

      final allOffline = repo.getAllOffline();
      expect(allOffline.length, equals(6));
      expect(repo.getById('nhis')?.serviceId, equals('nhis'));
      expect(repo.getById('ecg')?.serviceId, equals('ecg'));
      expect(repo.getById('unsupported_service'), isNull);

      final syncResult = await repo.syncFromFirestore();
      expect(syncResult, isFalse);

      // Verify AppStateProvider manages language, connectivity, ServiceGuidance list, and refreshAndSync
      final appState = AppStateProvider(repository: repo);
      await appState.initialize(enableHiveCache: false);
      expect(appState.linkedFirestoreAccount, equals('Yahyayakub006@gmail.com'));
      expect(appState.currentLanguage, equals('eng'));
      expect(appState.serviceGuidances.length, equals(6));

      await appState.setLanguage('twi');
      expect(appState.currentLanguage, equals('twi'));
      expect(appState.isTwi, isTrue);

      await appState.refreshAndSync();
      expect(appState.serviceGuidances.length, equals(6));
    });

    test('GeminiVoiceIntentService strict JSON contract and /tools/twi_tts/ offline Twi audio pipeline verification', () async {
      final mockGeminiClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['generationConfig']['responseMimeType'], equals('application/json'));
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {
                        'text': jsonEncode({
                          'transcript': 'Fa wo Ghana Card kɔ DVLA office',
                          'detected_language': 'twi',
                          'service_id': 'dvla',
                          'intent_category': 'procedures',
                          'confidence_score': 0.96,
                        }),
                      },
                    ],
                  },
                },
              ],
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final geminiService = GeminiVoiceIntentService(
        httpClient: mockGeminiClient,
        overrideGeminiApiKeyForTesting: 'test_gemini_key_placeholder',
      );

      final tempDir = await Directory.systemTemp.createTemp('akwaaba_gemini_');
      final tempWav = File('${tempDir.path}/voice_clip.wav');
      await tempWav.writeAsBytes([1, 2, 3, 4, 5]);

      final result = await geminiService.analyzeAudioClip(
        audioFile: tempWav,
        preferredLanguageCode: 'twi',
      );

      // Rule 6: Temp audio file MUST be deleted immediately in finally block
      expect(await tempWav.exists(), isFalse);
      expect(result.transcript, equals('Fa wo Ghana Card kɔ DVLA office'));
      expect(result.detectedLanguage, equals('twi'));
      expect(result.serviceId, equals('dvla'));
      expect(result.intentCategory, equals('procedures'));
      expect(result.confidenceScore, closeTo(0.96, 0.001));
      expect(
        result.offlineTwiAssetPath,
        equals('assets/audio/twi/dvla_procedures_twi.mp3'),
      );

      // Low confidence or out-of-scope query must clamp to 'unknown' (no freeform advice)
      final lowConf = GeminiVoiceIntentResult.fromJson({
        'transcript': 'What is the weather in Kumasi?',
        'detected_language': 'english',
        'service_id': 'dvla',
        'intent_category': 'procedures',
        'confidence_score': 0.30,
      });
      expect(lowConf.serviceId, equals('unknown'));
      expect(lowConf.intentCategory, equals('unknown'));
      expect(lowConf.isSupported, isFalse);

      // Verify /tools/twi_tts/curated_scripts.json & 24 generated MP3 assets in assets/audio/twi/
      final curatedFile = File('tools/twi_tts/curated_scripts.json');
      final pyScriptFile = File('tools/twi_tts/generate_twi_audio.py');
      expect(await curatedFile.exists(), isTrue);
      expect(await pyScriptFile.exists(), isTrue);

      final curatedList =
          jsonDecode(await curatedFile.readAsString()) as List<dynamic>;
      expect(curatedList.length, equals(24));

      for (final item in curatedList) {
        final map = item as Map<String, dynamic>;
        final sid = map['service_id'] as String;
        final iid = map['intent_category'] as String;
        final twiScript = map['twi_script'] as String;
        expect(twiScript, matches(RegExp(r'\[[^\]]+\]')));

        final assetFile = File('assets/audio/twi/${sid}_${iid}_twi.mp3');
        expect(await assetFile.exists(), isTrue,
            reason: 'Missing offline Twi asset ${assetFile.path}');
        expect(await assetFile.length(), greaterThan(0));
      }

      await tempDir.delete(recursive: true);
    });

    testWidgets('Voice Session (ActiveListeningScreen) and Confirmation Gate UI verification', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);

      // 1. Verify ActiveListeningScreen displays waveform, language badge, Stop & Submit, Cancel, and footer disclaimer
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: const ActiveListeningScreen(
              autoStartRecording: false,
              fallbackSimulatedTranscript: 'How much is a Ghana Passport?',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('listening_waveform_indicator')), findsOneWidget);
      expect(find.byKey(const Key('listening_language_badge')), findsOneWidget);
      expect(find.byKey(const Key('listening_stop_submit_button')), findsOneWidget);
      expect(find.byKey(const Key('listening_cancel_button')), findsOneWidget);
      expect(find.byKey(const Key('listening_footer_disclaimer')), findsOneWidget);

      // 2. Verify ConfirmationGateScreen displays transcript, service badge, intent goal, 3 action buttons, and student prototype footer disclaimer
      const mockGeminiResult = GeminiVoiceIntentResult(
        transcript: 'How much is a Ghana Passport?',
        detectedLanguage: 'english',
        serviceId: 'passport',
        intentCategory: 'fees',
        confidenceScore: 0.95,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: const ConfirmationGateScreen(
              initialTranscript: 'How much is a Ghana Passport?',
              initialIntentResult: mockGeminiResult,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('confirmation_gate_title')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_transcript_display')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_detected_service_badge')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_detected_intent_badge')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_proceed_button')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_edit_request_button')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_try_speaking_again_button')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_footer_disclaimer')), findsOneWidget);

      // Tap "Edit request (Type)" and verify pre-filled text box and Re-run Intent Matching button appear
      await tester.tap(find.byKey(const Key('confirmation_edit_request_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('confirmation_gate_text_field')), findsOneWidget);
      expect(find.byKey(const Key('confirmation_rerun_match_button')), findsOneWidget);
    });

    testWidgets('Curated Firestore service_guidance schema, offline caching, Guidance Detail screen, and OfflineStatusBanner verification', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // 1. Validate tools/firestore/service_guidance_seed.json (24 documents) against CuratedGuidanceDocument.fromJson
      final seedFile = File('tools/firestore/service_guidance_seed.json');
      expect(seedFile.existsSync(), isTrue);
      final rawList = jsonDecode(seedFile.readAsStringSync()) as List<dynamic>;
      expect(rawList.length, equals(24));

      for (final raw in rawList) {
        final doc = CuratedGuidanceDocument.fromJson(raw as Map<String, dynamic>);
        expect(doc.titleEn, isNotEmpty);
        expect(doc.titleTwi, isNotEmpty);
        expect(doc.stepsEn, isNotEmpty);
        expect(doc.stepsTwi, isNotEmpty);
        expect(doc.documentsEn, isNotEmpty);
        expect(doc.documentsTwi, isNotEmpty);
        expect(doc.indicativeFees.verified, isTrue);
        expect(doc.centresEn, isNotEmpty);
        expect(doc.officialSourceUrl, startsWith('https://'));
        expect(doc.lastVerifiedDate, isNotEmpty);
        expect(doc.audioTwiAsset, startsWith('assets/audio/twi/'));
      }

      // 2. Verify Guidance Detail screen with Play Twi Audio, Quick Toggle, English TTS, Official Source, and OfflineStatusBanner
      final provider = AkwaabaProvider();
      await provider.initialize(enableHiveCache: false);
      provider.setConnectivityOverrideForTesting(false);
      await provider.setLanguage(AppLanguage.twi);

      final nhisService = provider.getServiceById('nhis')!;
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider<AkwaabaProvider>.value(
            value: provider,
            child: ServiceGuidanceScreen(service: nhisService),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('offline_status_banner')), findsOneWidget);
      expect(find.byKey(const Key('play_twi_audio_button')), findsOneWidget);
      expect(find.byKey(const Key('guidance_quick_language_toggle')), findsOneWidget);
      expect(find.byKey(const Key('khaya_tts_speak_button')), findsOneWidget);
      expect(find.byKey(const Key('official_source_url_chip')), findsOneWidget);
      expect(find.byKey(const Key('last_verified_date_chip')), findsOneWidget);
    });
  });
}
