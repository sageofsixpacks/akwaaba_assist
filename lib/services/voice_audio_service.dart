import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart' as ja;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Manages temporary voice recording (`record`), free on-device English speech
/// synthesis (`flutter_tts`), pre-generated offline Twi audio playback
/// (`audioplayers` from `assets/audio/twi/{service_id}_{intent_category}_twi.mp3`),
/// and cached TTS file playback.
///
/// Enforces AGENTS.md Rule 6:
/// - Never persists user voice recordings; records to a temporary file that
///   is deleted immediately after transcription in a `finally` block.
class VoiceAudioService {
  AudioRecorder? _recorderInstance;
  ja.AudioPlayer? _justAudioPlayerInstance;
  ap.AudioPlayer? _assetAudioPlayerInstance;
  FlutterTts? _flutterTtsInstance;

  File? _activeRecordingFile;
  bool _isTtsSpeaking = false;
  bool _ttsInitialized = false;

  /// Adwoa Lee ("A Little Twi With Adwoa Lee") inspired Ghanaian Asante Twi
  /// warm female vocal profile:
  /// - [twiPitch]: 1.10 (warm, expressive female register; range 0.75..1.40)
  /// - [twiSpeechRate]: 0.43 (unhurried, clear pedagogical syllable timing; range 0.25..0.80)
  /// - [twiAssetPlaybackRate]: 0.94 (natural warm pacing for pre-generated MP3 assets)
  double _twiPitch = 1.10;
  double _twiSpeechRate = 0.43;
  double _twiAssetPlaybackRate = 0.94;

  /// On-device Ghanaian English (`en-GH`) vocal profile:
  double _englishPitch = 1.04;
  double _englishSpeechRate = 0.46;

  double get twiPitch => _twiPitch;
  double get twiSpeechRate => _twiSpeechRate;
  double get twiAssetPlaybackRate => _twiAssetPlaybackRate;
  double get englishPitch => _englishPitch;
  double get englishSpeechRate => _englishSpeechRate;

  /// Dynamically modifies pitch and speed for more human-like Twi and English
  /// voice replies across the app.
  void setVocalParameters({
    double? twiPitch,
    double? twiSpeechRate,
    double? twiAssetPlaybackRate,
    double? englishPitch,
    double? englishSpeechRate,
  }) {
    if (twiPitch != null) _twiPitch = twiPitch.clamp(0.75, 1.45);
    if (twiSpeechRate != null) _twiSpeechRate = twiSpeechRate.clamp(0.25, 0.85);
    if (twiAssetPlaybackRate != null) {
      _twiAssetPlaybackRate = twiAssetPlaybackRate.clamp(0.70, 1.25);
    }
    if (englishPitch != null) _englishPitch = englishPitch.clamp(0.75, 1.45);
    if (englishSpeechRate != null) {
      _englishSpeechRate = englishSpeechRate.clamp(0.25, 0.85);
    }
  }

  /// Remodels an Asante Twi script into warm, human-like Ghanaian Twi phonetic
  /// prosody modeled after Adwoa Lee ("A Little Twi With Adwoa Lee"):
  /// - Converts Akan open vowels (`ɛ` -> `eh`, `ɔ` -> `aw`) and palatal/labialized
  ///   digraphs (`ky` -> `ch`, `gy` -> `j`, `dw` -> `jw`, `tw` -> `chw`, `hy` -> `sh`,
  ///   `hw` -> `wh`, `ny` -> `ny`) into natural syllable clusters.
  /// - Inserts natural conversational micro-pauses (`, `) around code-switched
  ///   `[English]` terms and clause connectors (`sɛ`, `anaa`, `na`) so speech
  ///   flows with authentic Ghanaian cadence instead of robotic monotone.
  static String remodelTwiForAdwoaLeeProsody(String rawTwiScript) {
    var s = rawTwiScript.trim();
    if (s.isEmpty) return s;

    // 1. Add gentle prosodic pauses around bracketed [English] terms
    s = s.replaceAllMapped(
      RegExp(r'\[([^\]]+)\]'),
      (m) => ', ${m.group(1)!.trim()}, ',
    );

    // 2. Canonical Asante Twi lexicon & greeting prosody mapping
    const Map<String, String> lexicalMap = <String, String>{
      'akwaaba': 'Akwaa-ba',
      'mepa wo kyɛw': 'meh-paa wo chehw',
      'medaase': 'meh-daa-seh',
      'kasa kyerɛ me': 'ka-sa cheh-reh meh',
      'wɔ twi mu': 'waw Twii mu',
      'sɛnea': 'seh-nea',
      'sɛ wopɛ sɛ': 'seh wo-peh seh,',
      'wopɛ sɛ': 'wo-peh seh',
      'mepɛ sɛ': 'meh-peh seh',
      'woyɛ': 'wo-yeh',
      'foforɔ': 'foh-foh-raw',
      'krataa': 'kraa-taa',
      'nkrataa': 'n-kraa-taa',
      'foonu': 'foo-nu',
      'dwoada': 'Jwoa-da',
      'fiada': 'Fia-da',
      'kɔsi': 'kaw-si',
      'adwumayɛfoɔ': 'a-jwu-ma-yeh-faw',
      'adwumayɛbea': 'a-jwu-ma-yeh-bea',
      'dwumadibea': 'jwu-ma-di-bea',
      'mpanimfoɔ': 'm-pa-nim-faw',
      'apemfoɔ': 'a-pem-faw',
      'mmofra': 'm-moh-fra',
      'adansefoɔ': 'a-dan-seh-faw',
      'adanseɛ': 'a-dan-seh-eh',
      'nhwehwɛmu': 'n-wheh-wheh-mu',
      'gyinabea': 'ji-na-bea',
      'ahofadie': 'a-ho-fa-dieh',
      'mfeɛ': 'm-feh-eh',
      'dummenum': 'dum-meh-num',
      'dunsia': 'dun-sia',
      'aduɔson': 'a-ju-aw-son',
      'aduonum': 'a-ju-oh-num',
      'pɛpɛɛpɛ': 'peh-peh-eh-peh',
      'pɛnhyɛn': 'pen-shen',
      'kontabuo': 'kon-ta-buo',
      'kɛseyɛ': 'keh-seh-yeh',
      'boɔ': 'bo-aw',
      'nɔma': 'naw-ma',
      'bɔ': 'baw',
      'kɔ': 'kaw',
      'wɔ': 'waw',
      'tɔ': 'taw',
      'sɛn': 'sehn',
      'sɛ': 'seh',
      'yɛ': 'yeh',
      'hwɛ': 'wheh',
      'frɛ': 'freh',
      'paw': 'paow',
      'berɛ': 'beh-reh',
      'ɛsiane': 'eh-sia-neh',
      'ɛdi': 'eh-di',
      'ɛwɔ': 'eh-waw',
      'ɛtumi': 'eh-tu-mi',
      'bɛtumi': 'beh-tu-mi',
      'wobɛtumi': 'wo-beh-tu-mi',
      'kɔtwerɛ': 'kaw-chweh-reh',
      'worekɔtwerɛ': 'wo-reh-kaw-chweh-reh',
      'wɔretwerɛ': 'waw-reh-chweh-reh',
      'twerɛ': 'chweh-reh',
      'ntwa': 'n-chwa',
      'wɔntwa': 'wawn-chwa',
      'twam': 'chwaam',
      'sɔhwɛ': 'saw-wheh',
      'nya': 'nyaa',
    };

    lexicalMap.forEach((twiWord, phonetic) {
      s = s.replaceAllMapped(
        RegExp('\\b${RegExp.escape(twiWord)}\\b', caseSensitive: false),
        (_) => phonetic,
      );
    });

    // 3. Convert any remaining Akan digraphs & open vowels (ɛ, ɔ)
    s = s
        .replaceAll('ky', 'ch')
        .replaceAll('KY', 'Ch')
        .replaceAll('dw', 'jw')
        .replaceAll('DW', 'Jw')
        .replaceAll('tw', 'chw')
        .replaceAll('TW', 'Chw')
        .replaceAll('hy', 'sh')
        .replaceAll('HY', 'Sh')
        .replaceAll('hw', 'wh')
        .replaceAll('HW', 'Wh')
        .replaceAll('ɛ', 'eh')
        .replaceAll('Ɛ', 'Eh')
        .replaceAll('ɔ', 'aw')
        .replaceAll('Ɔ', 'Aw');

    // Clean up repeated commas/spaces for smooth breath phrasing
    s = s.replaceAll(RegExp(r'\s*,\s*,+\s*'), ', ');
    s = s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return s;
  }

  VoiceAudioService({
    AudioRecorder? recorder,
    ja.AudioPlayer? player,
    ap.AudioPlayer? assetAudioPlayer,
    FlutterTts? flutterTts,
  })  : _recorderInstance = recorder,
        _justAudioPlayerInstance = player,
        _assetAudioPlayerInstance = assetAudioPlayer,
        _flutterTtsInstance = flutterTts;

  AudioRecorder get _recorder => _recorderInstance ??= AudioRecorder();
  ja.AudioPlayer get _justAudioPlayer =>
      _justAudioPlayerInstance ??= ja.AudioPlayer();
  ap.AudioPlayer get _assetAudioPlayer =>
      _assetAudioPlayerInstance ??= ap.AudioPlayer();
  FlutterTts get _flutterTts => _flutterTtsInstance ??= FlutterTts();

  bool get isPlaying =>
      (_justAudioPlayerInstance?.playing ?? false) || _isTtsSpeaking;

  /// Resolves the canonical bundled asset path for a pre-generated offline Twi
  /// guidance audio file (`assets/audio/twi/{service_id}_{intent_category}_twi.mp3`).
  static String twiAssetPathFor({
    required String serviceId,
    required String intentCategory,
  }) {
    final svc = serviceId.trim().toLowerCase();
    final intent = intentCategory.trim().toLowerCase();
    return 'assets/audio/twi/${svc}_${intent}_twi.mp3';
  }

  Future<void> _ensureFlutterTtsConfigured() async {
    if (_ttsInitialized) return;
    _ttsInitialized = true;
    try {
      await _flutterTts.setLanguage('en-GH');
      await _flutterTts.setSpeechRate(0.48);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      _flutterTts.setStartHandler(() {
        _isTtsSpeaking = true;
      });
      _flutterTts.setCompletionHandler(() {
        _isTtsSpeaking = false;
      });
      _flutterTts.setCancelHandler(() {
        _isTtsSpeaking = false;
      });
      _flutterTts.setErrorHandler((_) {
        _isTtsSpeaking = false;
      });
    } catch (_) {
      // Ignore native plugin initialization errors in headless unit tests.
    }
  }

  /// Speaks English guidance text aloud for free on-device using native
  /// `flutter_tts` (`en-GH` / `en-US`) with humanized pitch and speed.
  Future<void> speakEnglishOnDevice(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await _ensureFlutterTtsConfigured();
    try {
      await _flutterTts.setLanguage('en-GH');
      await _flutterTts.setPitch(_englishPitch);
      await _flutterTts.setSpeechRate(_englishSpeechRate);
    } catch (_) {}
    _isTtsSpeaking = true;
    await _flutterTts.speak(trimmed);
  }

  /// Speaks any Twi script using the remodeled Adwoa Lee Ghanaian Asante Twi
  /// phonetic prosody, warm female pitch ([twiPitch] = 1.10), and measured
  /// pedagogical speed ([twiSpeechRate] = 0.43).
  Future<void> speakTwiWithAdwoaLeeCadence(String rawTwiScript) async {
    final remodeled = remodelTwiForAdwoaLeeProsody(rawTwiScript);
    if (remodeled.isEmpty) return;
    await _ensureFlutterTtsConfigured();
    try {
      await _flutterTts.setLanguage('en-GH');
      await _flutterTts.setPitch(_twiPitch);
      await _flutterTts.setSpeechRate(_twiSpeechRate);
    } catch (_) {}
    _isTtsSpeaking = true;
    await _flutterTts.speak(remodeled);
  }

  /// Plays a pre-generated offline Twi audio file bundled in
  /// `assets/audio/twi/{service_id}_{intent_category}_twi.mp3` using `audioplayers`
  /// with human-like playback pacing ([twiAssetPlaybackRate]), and supports
  /// remodeled Adwoa Lee Twi prosody fallback when [fallbackTwiScript] is provided.
  Future<void> playPreGeneratedTwiAsset({
    required String serviceId,
    required String intentCategory,
    String? fallbackTwiScript,
  }) async {
    final svc = serviceId.trim().toLowerCase();
    final intent = intentCategory.trim().toLowerCase();
    // AudioPlayers AssetSource automatically prefixes 'assets/' by default.
    final relativeAssetPath = 'audio/twi/${svc}_${intent}_twi.mp3';
    _isTtsSpeaking = true;
    try {
      await _assetAudioPlayer.stop();
      await _assetAudioPlayer.setPlaybackRate(_twiAssetPlaybackRate);
      await _assetAudioPlayer.play(ap.AssetSource(relativeAssetPath));
      if (fallbackTwiScript != null && fallbackTwiScript.trim().isNotEmpty) {
        await speakTwiWithAdwoaLeeCadence(fallbackTwiScript);
      }
    } finally {
      _isTtsSpeaking = false;
    }
  }

  /// Requests microphone permission and begins recording a 16kHz WAV file
  /// in the system temporary directory (supports Twi, English, or mixed speech).
  Future<File> startRecording() async {
    final status = await Permission.microphone.request();
    if (status.isPermanentlyDenied) {
      throw const VoiceAudioException(
        'Microphone permission is permanently denied. Enable Microphone access in Android Settings or switch to typing.',
      );
    }
    if (!status.isGranted) {
      final hasRecPerm = await _recorder.hasPermission();
      if (!hasRecPerm) {
        throw const VoiceAudioException(
          'Microphone permission is required for voice queries.',
        );
      }
    }

    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final tempFile = File('${tempDir.path}/akwaaba_query_$timestamp.wav');
    _activeRecordingFile = tempFile;

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: tempFile.path,
    );

    return tempFile;
  }

  /// Stops the active recording and returns the temporary [File] ready for
  /// transcription (which deletes it in its `finally` block).
  Future<File?> stopRecording() async {
    final path = await _recorder.stop();
    if (path != null && path.isNotEmpty) {
      return File(path);
    }
    return _activeRecordingFile;
  }

  /// Cancels an active recording and immediately deletes the temporary file.
  Future<void> cancelAndDeleteRecording() async {
    if (_recorderInstance != null) {
      try {
        await _recorderInstance!.stop();
      } catch (_) {}
    }
    final file = _activeRecordingFile;
    _activeRecordingFile = null;
    if (file != null && await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  /// Plays a cached TTS MP3 file (`<appDocsDir>/tts_<hash>.mp3`).
  /// Preserves the cached MP3 on disk so subsequent playbacks work offline.
  Future<void> playSynthesizedFile(File audioFile) async {
    await _justAudioPlayer.setFilePath(audioFile.path);
    await _justAudioPlayer.play();
  }

  /// Plays raw synthesized TTS bytes using a temporary playback file.
  Future<void> playSynthesizedAudio(Uint8List audioBytes) async {
    final tempDir = await getTemporaryDirectory();
    final tempPlaybackFile = File(
      '${tempDir.path}/akwaaba_tts_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await tempPlaybackFile.writeAsBytes(audioBytes, flush: true);
    try {
      await _justAudioPlayer.setFilePath(tempPlaybackFile.path);
      await _justAudioPlayer.play();
    } finally {
      try {
        if (await tempPlaybackFile.exists()) {
          await tempPlaybackFile.delete();
        }
      } catch (_) {}
    }
  }

  Future<void> stopPlayback() async {
    _isTtsSpeaking = false;
    if (_flutterTtsInstance != null) {
      try {
        await _flutterTtsInstance!.stop();
      } catch (_) {}
    }
    if (_assetAudioPlayerInstance != null) {
      try {
        await _assetAudioPlayerInstance!.stop();
      } catch (_) {}
    }
    if (_justAudioPlayerInstance != null) {
      try {
        await _justAudioPlayerInstance!.stop();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await cancelAndDeleteRecording();
    if (_flutterTtsInstance != null) {
      try {
        await _flutterTtsInstance!.stop();
      } catch (_) {}
    }
    if (_assetAudioPlayerInstance != null) {
      try {
        await _assetAudioPlayerInstance!.dispose();
      } catch (_) {}
    }
    if (_justAudioPlayerInstance != null) {
      try {
        await _justAudioPlayerInstance!.dispose();
      } catch (_) {}
    }
    if (_recorderInstance != null) {
      try {
        await _recorderInstance!.dispose();
      } catch (_) {}
    }
  }
}

class VoiceAudioException implements Exception {
  final String message;
  const VoiceAudioException(this.message);

  @override
  String toString() => message;
}
