import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import 'package:akwaaba_assist/models/service_guidance.dart';
import 'package:akwaaba_assist/services/guidance_repository.dart';
import 'package:akwaaba_assist/services/voice_audio_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('3. Offline Cache & stable-twi-tts Audio Asset Mapper Unit Tests', () {
    test('loads all 6 services and 24 curated documents offline with last_verified_date and official_source_url', () async {
      final repo = GuidanceRepository();
      await repo.initialize(enableHiveCache: false);

      final allServices = repo.getAllOffline();
      expect(allServices.length, equals(6));
      expect(
        allServices.map((s) => s.serviceId).toSet(),
        equals({'nhis', 'ghana_card', 'passport', 'dvla', 'ecg', 'ssnit'}),
      );

      final allCuratedDocs = repo.getAllCuratedDocumentsOffline();
      expect(allCuratedDocs.length, equals(24));

      for (final doc in allCuratedDocs) {
        expect(doc.lastVerifiedDate, isNotEmpty,
            reason: 'Missing last_verified_date on ${doc.documentId}');
        expect(doc.officialSourceUrl, startsWith('https://'),
            reason: 'Invalid official_source_url on ${doc.documentId}');
        expect(doc.indicativeFees.verified, isTrue);
        expect(doc.stepsEn, isNotEmpty);
        expect(doc.stepsTwi, isNotEmpty);
      }
    });

    test('maps every (service_id, intent_category) pair to its bundled stable-twi-tts MP3 asset on disk', () async {
      final repo = GuidanceRepository();
      await repo.initialize(enableHiveCache: false);

      for (final serviceId in GuidanceRepository.canonicalServiceOrder) {
        for (final intent in ServiceGuidance.requiredIntentKeys) {
          final expectedPath = VoiceAudioService.twiAssetPathFor(
            serviceId: serviceId,
            intentCategory: intent,
          );
          expect(
            expectedPath,
            equals('assets/audio/twi/${serviceId}_${intent}_twi.mp3'),
          );

          final curatedDoc = repo.getCuratedDocumentOffline(
            serviceId: serviceId,
            intentCategory: intent,
          );
          expect(curatedDoc, isNotNull);
          expect(curatedDoc!.audioTwiAsset, equals(expectedPath));

          // Verify physical bundled MP3 exists and is non-empty for offline playback
          final assetFile = File(expectedPath);
          expect(
            await assetFile.exists(),
            isTrue,
            reason: 'Expected bundled offline Twi audio file at $expectedPath',
          );
          expect(await assetFile.length(), greaterThan(0));
        }
      }
    });

    test('syncFromFirestore fails silently when offline/unconfigured without breaking offline cache', () async {
      final repo = GuidanceRepository();
      await repo.initialize(enableHiveCache: false);

      final synced = await repo.syncFromFirestore();
      expect(synced, isFalse);

      // Offline cache remains completely intact after failed cloud sync
      expect(repo.getAllOffline().length, equals(6));
      expect(repo.getById('passport')?.officialSourceUrl,
          equals('https://passport.mfa.gov.gh'));
      expect(repo.getById('out_of_scope_agency'), isNull);
    });
  });
}
