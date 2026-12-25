import 'dart:async';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../models/app_language.dart';
import '../models/guidance_entry.dart';
import '../services/gemini_voice_intent_service.dart';
import '../services/guidance_repository.dart';
import '../services/intent_classifier.dart';
import '../services/khaya_ai_service.dart';
import '../services/privacy_sanitizer.dart';
import '../services/voice_audio_service.dart';
import 'app_state_provider.dart';

/// Unified voice and application state provider for Akwaaba Assist.
///
/// Extends [AppStateProvider] (`ChangeNotifier` + `connectivity_plus` + Hive
/// persistence) and adds:
/// - Voice capture (`record`) & multimodal transcription/classification via
///   [GeminiVoiceIntentService] (with [KhayaAiService] Unified v1 ASR support)
///   and automatic temporary file deletion in a `finally` block (Rule 6).
/// - Mandatory Confirmation Gate state ("Is this what you asked?" with text-edit
///   fallback) before navigating to any guidance screen (Rule 7).
/// - Offline Twi audio playback (`assets/audio/twi/{service_id}_{intent_category}_twi.mp3`
///   via `audioplayers`), free on-device English TTS (`flutter_tts`), and
///   cached Khaya AI TTS MP3 playback.
class AkwaabaProvider extends AppStateProvider {
  final KhayaAiService _khayaService;
  final GeminiVoiceIntentService _geminiVoiceService;
  final VoiceAudioService _audioService;

  bool _isRecording = false;
  bool _isTranscribing = false;
  bool _isSpeaking = false;

  /// Holds the pending voice transcript that MUST pass through the Confirmation
  /// Gate screen ("Is this what you asked?") before guidance is shown (Rule 7).
  String? _pendingConfirmationTranscript;
  GeminiVoiceIntentResult? _lastVoiceIntentResult;
  bool _pendingQueryHadRedactedIds = false;
  String? _lastStatusBanner;

  AkwaabaProvider({
    GuidanceRepository? repository,
    KhayaAiService? khayaService,
    GeminiVoiceIntentService? geminiVoiceService,
    VoiceAudioService? audioService,
    Connectivity? connectivity,
    BoundedIntentClassifier? classifier,
  })  : _khayaService = khayaService ?? KhayaAiService(),
        _geminiVoiceService = geminiVoiceService ??
            GeminiVoiceIntentService(
              khayaFallbackService: khayaService ?? KhayaAiService(),
              localClassifier: classifier ?? const BoundedIntentClassifier(),
            ),
        _audioService = audioService ?? VoiceAudioService(),
        super(
          repository: repository,
          connectivity: connectivity,
          classifier: classifier,
        );

  bool get isRecording => _isRecording;
  bool get isTranscribing => _isTranscribing;
  bool get isSpeaking => _isSpeaking;
  bool get isKhayaConfigured => _khayaService.isConfigured;
  bool get isGeminiConfigured => _geminiVoiceService.isConfigured;
  GeminiVoiceIntentService get geminiVoiceService => _geminiVoiceService;
  VoiceAudioService get audioService => _audioService;
  GeminiVoiceIntentResult? get lastVoiceIntentResult => _lastVoiceIntentResult;

  String? get pendingConfirmationTranscript => _pendingConfirmationTranscript;
  bool get pendingQueryHadRedactedIds => _pendingQueryHadRedactedIds;
  String? get lastStatusBanner => _lastStatusBanner;

  /// Starts recording a voice query to a temporary WAV file.
  Future<bool> startVoiceCapture() async {
    _lastStatusBanner = null;
    try {
      await _audioService.startRecording();
      _isRecording = true;
      notifyListeners();
      return true;
    } catch (e) {
      _isRecording = false;
      _lastStatusBanner = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Cancels an active voice recording and immediately deletes the temporary
  /// audio file from device storage (AGENTS.md Rule 6).
  Future<void> cancelVoiceCapture() async {
    _isRecording = false;
    _isTranscribing = false;
    await _audioService.cancelAndDeleteRecording();
    notifyListeners();
  }

  /// Stops voice capture, submits the temporary WAV clip to
  /// [GeminiVoiceIntentService.analyzeAudioClip] (which deletes the temp file
  /// in its `finally` block per Rule 6), and returns the strict 5-field
  /// [GeminiVoiceIntentResult] for the Confirmation Screen (Rule 7).
  Future<GeminiVoiceIntentResult> stopVoiceCaptureAndAnalyze({
    String? simulatedTranscriptForFallback,
  }) async {
    await stopVoiceCaptureAndPrepareConfirmation(
      simulatedTranscriptForFallback: simulatedTranscriptForFallback,
    );
    return _lastVoiceIntentResult ??
        _geminiVoiceService.classifyTextOffline(
          _pendingConfirmationTranscript ?? '',
          preferredLanguageCode: currentLanguage,
        );
  }

  /// Re-runs [GeminiVoiceIntentService.analyzeTextQuery] on a user-edited
  /// transcript from the Confirmation Screen ("Edit request (Type)").
  Future<GeminiVoiceIntentResult> reanalyzeTextQuery(String editedText) async {
    _isTranscribing = true;
    _lastStatusBanner = null;
    notifyListeners();

    try {
      final result = await _geminiVoiceService.analyzeTextQuery(
        queryText: editedText,
        preferredLanguageCode: currentLanguage,
      );
      _lastVoiceIntentResult = result;
      _pendingConfirmationTranscript = result.transcript;
      _pendingQueryHadRedactedIds = result.hadRedactedPersonalIds;
      return result;
    } finally {
      _isTranscribing = false;
      notifyListeners();
    }
  }

  /// Stops voice capture, sends the temporary WAV file to Gemini / Khaya ASR
  /// (which deletes the temporary file in its `finally` block per Rule 6),
  /// scrubs any personal IDs (Rule 6), and populates [pendingConfirmationTranscript]
  /// for the Confirmation Gate screen (Rule 7).
  Future<String> stopVoiceCaptureAndPrepareConfirmation({
    String? simulatedTranscriptForFallback,
  }) async {
    _isRecording = false;
    _isTranscribing = true;
    _lastStatusBanner = null;
    notifyListeners();

    File? recordedFile;
    String rawTranscript = '';

    try {
      recordedFile = await _audioService.stopRecording();
      if (recordedFile != null && await recordedFile.exists()) {
        final intentResult = await _geminiVoiceService.analyzeAudioClip(
          audioFile: recordedFile,
          preferredLanguageCode: currentLanguage,
        );
        _lastVoiceIntentResult = intentResult;
        rawTranscript = intentResult.transcript;
      } else if (simulatedTranscriptForFallback != null) {
        rawTranscript = simulatedTranscriptForFallback;
        _lastVoiceIntentResult = _geminiVoiceService.classifyTextOffline(
          rawTranscript,
          preferredLanguageCode: currentLanguage,
        );
      }
    } catch (e) {
      _lastStatusBanner = e.toString();
      rawTranscript = simulatedTranscriptForFallback ?? '';
    } finally {
      // Double-check temporary audio deletion (Rule 6) even if stopRecording
      // failed before KhayaAiService.transcribeAudio was reached.
      if (recordedFile != null) {
        try {
          if (await recordedFile.exists()) {
            await recordedFile.delete();
          }
        } catch (_) {}
      }
      _isTranscribing = false;
    }

    return prepareConfirmationGate(rawTranscript);
  }

  /// Prepares any voice transcript (or simulated voice prompt) for the
  /// mandatory Confirmation Gate ("Is this what you asked?", Rule 7) while
  /// scrubbing personal IDs (Rule 6).
  String prepareConfirmationGate(String rawTranscript) {
    final sanitized = PrivacySanitizer.sanitizeQuery(rawTranscript);
    _pendingConfirmationTranscript = sanitized.sanitizedText;
    _pendingQueryHadRedactedIds = sanitized.hadRedactions;
    notifyListeners();
    return sanitized.sanitizedText;
  }

  void clearPendingConfirmation() {
    _pendingConfirmationTranscript = null;
    _pendingQueryHadRedactedIds = false;
    notifyListeners();
  }

  /// Narrates a guidance entry aloud:
  /// - In Twi (`twi`): plays the pre-generated offline Twi audio asset
  ///   (`assets/audio/twi/{service_id}_{intent_category}_twi.mp3`) via
  ///   `audioplayers`, falling back to cached Khaya AI TTS MP3 if unavailable.
  /// - In English (`eng`): speaks aloud for free on-device using native
  ///   `flutter_tts`, falling back to cached Khaya AI TTS MP3 if unavailable.
  Future<void> speakGuidance(
    GuidanceEntry entry, {
    String? overrideLanguageCode,
  }) async {
    if (_isSpeaking) {
      await stopSpeaking();
      return;
    }

    final targetLang = overrideLanguageCode ?? currentLanguage;
    _isSpeaking = true;
    _lastStatusBanner = null;
    notifyListeners();

    try {
      final script = entry.buildTtsScript(targetLang);
      if (targetLang == AppLanguage.twi) {
        try {
          await _audioService.playPreGeneratedTwiAsset(
            serviceId: entry.serviceId,
            intentCategory: entry.intent,
            fallbackTwiScript: script,
          );
          return;
        } catch (_) {
          // Fallback to remodeled Adwoa Lee Twi cadence & Khaya AI TTS MP3 cache.
          try {
            await _audioService.speakTwiWithAdwoaLeeCadence(script);
            return;
          } catch (_) {}
        }
      } else {
        try {
          await _audioService.speakEnglishOnDevice(script);
          return;
        } catch (_) {
          // Fallback to Khaya AI TTS MP3 cache if flutter_tts is unavailable.
        }
      }

      final cachedMp3File = await _khayaService.synthesizeSpeech(
        text: script,
        languageCode: targetLang,
      );
      await _audioService.playSynthesizedFile(cachedMp3File);
    } catch (e) {
      _lastStatusBanner = e.toString();
    } finally {
      _isSpeaking = false;
      notifyListeners();
    }
  }

  Future<void> stopSpeaking() async {
    await _audioService.stopPlayback();
    _isSpeaking = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }
}
