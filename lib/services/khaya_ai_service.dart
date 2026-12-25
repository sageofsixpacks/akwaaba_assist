import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// REST client for the Khaya AI Unified v1 API (`https://api.khaya.ai`)
/// powering Speech-to-Text (ASR), Text-to-Speech (TTS) with local SHA-256 MP3
/// caching, and Neural Machine Translation.
///
/// Strictly enforces AGENTS.md Rules 5 & 6:
/// - Rule 5: Exclusively uses `https://api.khaya.ai` with
///   `Authorization: Bearer <KHAYA_API_KEY>` loaded via
///   `const String.fromEnvironment('KHAYA_API_KEY')` (never hardcoded).
/// - Rule 6: Unconditionally deletes temporary recorded voice query audio files
///   immediately after ASR transcription inside a `finally` block.
class KhayaAiService {
  static const String baseUrl = 'https://api.khaya.ai';

  /// Maximum allowed upload size for ASR recordings: 25 MB.
  static const int maxAudioFileSizeBytes = 25 * 1024 * 1024;

  /// Standard timeout for Khaya AI ASR, TTS, and Translation requests.
  static const Duration requestTimeout = Duration(seconds: 30);

  /// Compile-time environment API key (`--dart-define=KHAYA_API_KEY=...`).
  /// Never hardcoded (AGENTS.md Rule 5).
  static const String _envApiKey = String.fromEnvironment('KHAYA_API_KEY');

  final http.Client _httpClient;
  final String? _overrideApiKeyForTesting;
  final Future<Directory> Function()? _documentsDirectoryProvider;

  KhayaAiService({
    http.Client? httpClient,
    String? overrideApiKeyForTesting,
    Future<Directory> Function()? documentsDirectoryProvider,
  })  : _httpClient = httpClient ?? http.Client(),
        _overrideApiKeyForTesting = overrideApiKeyForTesting,
        _documentsDirectoryProvider = documentsDirectoryProvider;

  String get _apiKey => (_overrideApiKeyForTesting ?? _envApiKey).trim();

  bool get isConfigured => _apiKey.isNotEmpty;

  Map<String, String> _buildHeaders({
    required String contentType,
    String accept = 'application/json',
  }) {
    return <String, String>{
      'Authorization': 'Bearer $_apiKey',
      'Content-Type': contentType,
      'Accept': accept,
    };
  }

  /// Computes the deterministic SHA-256 hash for `$languageCode|$speakerId|$text`
  /// used to name cached TTS audio files (`tts_<hash>.mp3`).
  static String computeTtsCacheHash({
    required String text,
    required String languageCode,
    String speakerId = 'female',
  }) {
    final payload = '$languageCode|$speakerId|$text';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  Future<Directory> _resolveAppDocsDir() async {
    final provider = _documentsDirectoryProvider;
    if (provider != null) {
      return provider();
    }
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      // Fallback to system temp directory in headless unit test environments.
      return Directory.systemTemp;
    }
  }

  /// 1. Transcribes a recorded audio file using Khaya AI Unified v1 ASR
  /// (`POST /asr/v1/transcribe?language=$languageCode`):
  /// - Enforces a 25 MB file-size check before uploading.
  /// - POSTs raw audio bytes with `Content-Type: $mimeType` and a 30-second timeout.
  /// - Parses and returns the trimmed transcript string.
  /// - Deletes the temporary `audioFile` immediately in a `finally` block (Rule 6).
  Future<String> transcribeAudio({
    required File audioFile,
    required String languageCode,
    String mimeType = 'audio/wav',
  }) async {
    try {
      if (!await audioFile.exists()) {
        throw const KhayaApiException(
          'Recorded audio file could not be found. Please tap the microphone and try speaking again.',
        );
      }

      final fileSize = await audioFile.length();
      if (fileSize <= 0) {
        throw const KhayaApiException(
          'Recorded audio file is empty. Please speak clearly into the microphone and try again.',
        );
      }

      if (fileSize > maxAudioFileSizeBytes) {
        throw KhayaApiException.fileTooLarge(fileSize);
      }

      if (!isConfigured) {
        throw KhayaApiException.unauthorized(
          details:
              'KHAYA_API_KEY is not configured. Launch with --dart-define=KHAYA_API_KEY=<your_key> or type your question in the text box.',
        );
      }

      final audioBytes = await audioFile.readAsBytes();
      final uri = Uri.parse('$baseUrl/asr/v1/transcribe').replace(
        queryParameters: <String, String>{
          'language': languageCode.trim(),
        },
      );

      final http.Response response;
      try {
        response = await _httpClient
            .post(
              uri,
              headers: _buildHeaders(
                contentType: mimeType,
                accept: 'application/json',
              ),
              body: audioBytes,
            )
            .timeout(requestTimeout);
      } on TimeoutException {
        throw KhayaApiException.timeout();
      } on SocketException {
        throw KhayaApiException.noInternet();
      } on http.ClientException {
        throw KhayaApiException.noInternet();
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final transcript = _extractTranscript(response.body);
        if (transcript.isNotEmpty) {
          return transcript;
        }
        throw const KhayaApiException(
          'Khaya AI ASR returned an empty transcript. Please try speaking again or type your question below.',
        );
      }

      throw KhayaApiException.fromHttpResponse(
        response.statusCode,
        response.body,
      );
    } finally {
      // AGENTS.md Rule 6: Delete temporary audio files immediately after ASR transcription.
      await _safeDeleteFile(audioFile);
    }
  }

  /// Backward-compatible alias for [transcribeAudio].
  Future<String> transcribeAudioFile({
    required File audioFile,
    required String languageCode,
    String mimeType = 'audio/wav',
  }) {
    return transcribeAudio(
      audioFile: audioFile,
      languageCode: languageCode,
      mimeType: mimeType,
    );
  }

  /// 2. Synthesizes speech from text using Khaya AI Unified v1 TTS
  /// (`POST /tts/v1/synthesize`) with offline-first SHA-256 MP3 caching:
  /// - Generates a SHA-256 hash of `$languageCode|$speakerId|$text` and checks
  ///   `<appDocsDir>/tts_<hash>.mp3` first.
  /// - If the cached MP3 exists and is non-empty, returns it immediately
  ///   (0 API credits consumed, works 100% offline).
  /// - Otherwise, POSTs JSON `{text, language, speaker_id, format: 'mp3', stream: false}`
  ///   to `/tts/v1/synthesize`, saves the binary MP3 to disk, and returns the [File].
  Future<File> synthesizeSpeech({
    required String text,
    required String languageCode,
    String speakerId = 'female',
  }) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      throw const KhayaApiException(
        'Cannot synthesize empty text for audio playback.',
      );
    }

    final normalizedLang = languageCode.trim();
    final normalizedSpeaker = speakerId.trim().isEmpty ? 'female' : speakerId.trim();

    final hash = computeTtsCacheHash(
      text: trimmedText,
      languageCode: normalizedLang,
      speakerId: normalizedSpeaker,
    );

    final docsDir = await _resolveAppDocsDir();
    final cachedFile = File('${docsDir.path}/tts_$hash.mp3');

    // Return cached MP3 immediately if it exists and is non-empty (0 API credits, works offline).
    if (await cachedFile.exists()) {
      final cachedLength = await cachedFile.length();
      if (cachedLength > 0) {
        return cachedFile;
      }
    }

    if (!isConfigured) {
      throw KhayaApiException.unauthorized(
        details:
            'KHAYA_API_KEY is not configured and this audio clip is not cached yet. Launch with --dart-define=KHAYA_API_KEY=<your_key>.',
      );
    }

    final uri = Uri.parse('$baseUrl/tts/v1/synthesize');
    final payload = jsonEncode(<String, dynamic>{
      'text': trimmedText,
      'language': normalizedLang,
      'speaker_id': normalizedSpeaker,
      'format': 'mp3',
      'stream': false,
    });

    final http.Response response;
    try {
      response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(
              contentType: 'application/json',
              accept:
                  'audio/mpeg, audio/mp3, application/octet-stream, application/json',
            ),
            body: payload,
          )
          .timeout(requestTimeout);
    } on TimeoutException {
      throw KhayaApiException.timeout();
    } on SocketException {
      throw KhayaApiException.noInternet();
    } on http.ClientException {
      throw KhayaApiException.noInternet();
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final mp3Bytes = _extractAudioBytes(response);
      if (mp3Bytes.isEmpty) {
        throw const KhayaApiException(
          'Khaya AI TTS returned an empty audio stream. Please try again later.',
        );
      }

      await cachedFile.parent.create(recursive: true);
      await cachedFile.writeAsBytes(mp3Bytes, flush: true);
      return cachedFile;
    }

    throw KhayaApiException.fromHttpResponse(
      response.statusCode,
      response.body,
    );
  }

  /// 3. Translates text between Ghanaian languages and English via Khaya AI
  /// Unified v1 Translation API (`POST /translate/v1/translate`) as an optional
  /// fallback when translating user queries.
  Future<String> translateText({
    required String text,
    required String sourceLanguage,
    required String targetLanguage,
  }) async {
    final trimmed = text.trim();
    final src = sourceLanguage.trim();
    final tgt = targetLanguage.trim();

    if (trimmed.isEmpty || src == tgt) {
      return trimmed;
    }

    if (!isConfigured) {
      throw KhayaApiException.unauthorized();
    }

    final uri = Uri.parse('$baseUrl/translate/v1/translate');
    final payload = jsonEncode(<String, dynamic>{
      'text': trimmed,
      'in': trimmed,
      'source_language': src,
      'target_language': tgt,
      'lang': '$src-$tgt',
    });

    final http.Response response;
    try {
      response = await _httpClient
          .post(
            uri,
            headers: _buildHeaders(
              contentType: 'application/json',
              accept: 'application/json',
            ),
            body: payload,
          )
          .timeout(requestTimeout);
    } on TimeoutException {
      throw KhayaApiException.timeout();
    } on SocketException {
      throw KhayaApiException.noInternet();
    } on http.ClientException {
      throw KhayaApiException.noInternet();
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final translated = _extractTranslation(response.body);
      if (translated.isNotEmpty) {
        return translated;
      }
      throw const KhayaApiException(
        'Khaya AI returned an empty translation response.',
      );
    }

    throw KhayaApiException.fromHttpResponse(
      response.statusCode,
      response.body,
    );
  }

  static String _extractTranscript(String responseBody) {
    final trimmedBody = responseBody.trim();
    if (trimmedBody.isEmpty) return '';

    try {
      final decoded = jsonDecode(trimmedBody);
      if (decoded is Map<String, dynamic>) {
        final direct = decoded['text'] ??
            decoded['transcript'] ??
            decoded['transcription'] ??
            (decoded['data'] is Map ? decoded['data']['text'] : null);
        if (direct != null) {
          return direct.toString().trim();
        }
      } else if (decoded is String) {
        return decoded.trim();
      }
    } catch (_) {
      // If response body is plain text rather than JSON, return trimmed string.
      if (!trimmedBody.startsWith('{') && !trimmedBody.startsWith('[')) {
        return trimmedBody;
      }
    }
    return '';
  }

  static String _extractTranslation(String responseBody) {
    final trimmedBody = responseBody.trim();
    if (trimmedBody.isEmpty) return '';

    try {
      final decoded = jsonDecode(trimmedBody);
      if (decoded is Map<String, dynamic>) {
        final direct = decoded['translation'] ??
            decoded['translated_text'] ??
            decoded['out'] ??
            decoded['text'] ??
            (decoded['data'] is Map ? decoded['data']['translation'] : null);
        if (direct != null) {
          return direct.toString().trim();
        }
      } else if (decoded is String) {
        return decoded.trim();
      }
    } catch (_) {
      if (!trimmedBody.startsWith('{') && !trimmedBody.startsWith('[')) {
        return trimmedBody;
      }
    }
    return '';
  }

  static Uint8List _extractAudioBytes(http.Response response) {
    final contentType = (response.headers['content-type'] ?? '').toLowerCase();
    if (contentType.contains('application/json')) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final b64 = decoded['audio_base64'] ??
              decoded['audio'] ??
              decoded['data'];
          if (b64 is String && b64.trim().isNotEmpty) {
            return base64Decode(b64.trim());
          }
        }
      } catch (_) {}
    }
    return response.bodyBytes;
  }

  static Future<void> _safeDeleteFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore OS file-deletion errors so cleanup never crashes the caller.
    }
  }
}

/// 4. Custom exception for Khaya AI Unified v1 API failures with user-friendly
/// messages for HTTP 401 (missing/invalid key), 402 (credits exhausted),
/// 429 (rate limited), 413 (file > 25 MB), timeouts, and no-internet errors.
class KhayaApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isTimeout;
  final bool isOffline;

  const KhayaApiException(
    this.message, {
    this.statusCode,
    this.isTimeout = false,
    this.isOffline = false,
  });

  /// HTTP 401 — Missing or invalid `KHAYA_API_KEY`.
  factory KhayaApiException.unauthorized({String? details}) {
    return KhayaApiException(
      details ??
          'Khaya AI authentication failed (HTTP 401): Missing or invalid API key. Please check your KHAYA_API_KEY configuration or continue with text input.',
      statusCode: 401,
    );
  }

  /// HTTP 402 — Khaya AI API credits exhausted.
  factory KhayaApiException.creditsExhausted() {
    return const KhayaApiException(
      'Khaya AI voice credits are exhausted (HTTP 402). Live voice synthesis and transcription are paused, but all offline text guidance and cached audio remain available.',
      statusCode: 402,
    );
  }

  /// HTTP 429 — Rate limit exceeded.
  factory KhayaApiException.rateLimited() {
    return const KhayaApiException(
      'Khaya AI rate limit reached (HTTP 429). Too many requests were sent in a short moment; please wait a few seconds and try again.',
      statusCode: 429,
    );
  }

  /// HTTP 413 — Audio file exceeds the 25 MB limit.
  factory KhayaApiException.fileTooLarge(int actualBytes) {
    final sizeMb = (actualBytes / (1024 * 1024)).toStringAsFixed(1);
    return KhayaApiException(
      'Audio recording is too large ($sizeMb MB). Maximum allowed file size is 25 MB. Please record a shorter question.',
      statusCode: 413,
    );
  }

  /// Network timeout (30 seconds).
  factory KhayaApiException.timeout() {
    return const KhayaApiException(
      'Khaya AI voice request timed out after 30 seconds due to a slow connection. Please try again or edit your question using text.',
      isTimeout: true,
    );
  }

  /// No internet connection / socket failure.
  factory KhayaApiException.noInternet() {
    return const KhayaApiException(
      'No internet connection available. Live voice transcription requires internet access, but you can browse all 6 public services offline or play cached audio.',
      isOffline: true,
    );
  }

  /// Maps an HTTP failure status code (`401`, `402`, `429`, `413`, `5xx`, etc.)
  /// to a user-friendly [KhayaApiException].
  factory KhayaApiException.fromHttpResponse(
    int statusCode, [
    String? responseBody,
  ]) {
    switch (statusCode) {
      case 401:
      case 403:
        return KhayaApiException.unauthorized();
      case 402:
        return KhayaApiException.creditsExhausted();
      case 413:
        return const KhayaApiException(
          'Audio recording exceeds the 25 MB maximum upload limit (HTTP 413). Please record a shorter question.',
          statusCode: 413,
        );
      case 429:
        return KhayaApiException.rateLimited();
      default:
        if (statusCode >= 500) {
          return KhayaApiException(
            'Khaya AI voice server is temporarily unavailable (HTTP $statusCode). Please try again shortly or use text search.',
            statusCode: statusCode,
          );
        }
        return KhayaApiException(
          'Khaya AI request could not be completed (HTTP $statusCode). Please try again or type your question.',
          statusCode: statusCode,
        );
    }
  }

  @override
  String toString() => message;
}

/// Alias for backward compatibility across existing services and tests.
typedef KhayaAiException = KhayaApiException;
