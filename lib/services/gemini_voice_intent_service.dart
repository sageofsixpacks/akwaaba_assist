import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;

import '../config/env_config.dart';
import '../models/app_language.dart';
import 'guidance_repository.dart';
import 'intent_classifier.dart';
import 'khaya_ai_service.dart';
import 'privacy_sanitizer.dart';

/// Immutable structured result returned by [GeminiVoiceIntentService].
///
/// Strictly enforces the bounded JSON contract:
/// - `transcript`: exact text of what the user said (in Twi or English),
///   scrubbed of any personal IDs via [PrivacySanitizer] (AGENTS.md Rule 6).
/// - `detected_language`: strictly `"twi"` or `"english"`.
/// - `service_id`: strictly one of `nhis`, `ghana_card`, `passport`, `dvla`,
///   `ecg`, `ssnit`, or `unknown`.
/// - `intent_category`: strictly one of `procedures`, `documents`, `fees`,
///   `centres`, or `unknown`.
/// - `confidence_score`: `0.0` to `1.0`.
///
/// Never contains freeform government advice. When a query is outside the 6
/// supported services or confidence is below threshold, `service_id` and/or
/// `intent_category` are set to `"unknown"` to trigger a safe fallback.
@immutable
class GeminiVoiceIntentResult {
  final String transcript;
  final String detectedLanguage;
  final String serviceId;
  final String intentCategory;
  final double confidenceScore;
  final bool hadRedactedPersonalIds;

  const GeminiVoiceIntentResult({
    required this.transcript,
    required this.detectedLanguage,
    required this.serviceId,
    required this.intentCategory,
    required this.confidenceScore,
    this.hadRedactedPersonalIds = false,
  });

  static const Set<String> allowedServices = <String>{
    'nhis',
    'ghana_card',
    'passport',
    'dvla',
    'ecg',
    'ssnit',
    'unknown',
  };

  static const Set<String> allowedIntents = <String>{
    'procedures',
    'documents',
    'fees',
    'centres',
    'unknown',
  };

  static const Set<String> allowedLanguages = <String>{
    'twi',
    'english',
  };

  /// Low-confidence threshold below which results are clamped to `'unknown'`.
  static const double minSupportedConfidence = 0.55;

  bool get isSupported =>
      serviceId != 'unknown' &&
      intentCategory != 'unknown' &&
      confidenceScore >= minSupportedConfidence;

  /// Maps `detected_language` (`"twi"` or `"english"`) to ISO 639-3 (`"twi"` or `"eng"`).
  String get isoLanguageCode =>
      detectedLanguage == 'twi' ? AppLanguage.twi : AppLanguage.english;

  /// Returns the offline Twi asset path (`assets/audio/twi/{service_id}_{intent_category}_twi.mp3`)
  /// when [isSupported] is `true`.
  String? get offlineTwiAssetPath => isSupported
      ? 'assets/audio/twi/${serviceId}_${intentCategory}_twi.mp3'
      : null;

  factory GeminiVoiceIntentResult.fromJson(
    Map<String, dynamic> json, {
    bool hadRedactedPersonalIds = false,
  }) {
    final rawTranscript = (json['transcript'] ?? '').toString().trim();
    final sanitized = PrivacySanitizer.sanitizeQuery(rawTranscript);

    final rawLang = (json['detected_language'] ?? 'english')
        .toString()
        .trim()
        .toLowerCase();
    final normalizedLang =
        (rawLang == 'twi' || rawLang == 'akan') ? 'twi' : 'english';

    var rawService =
        (json['service_id'] ?? 'unknown').toString().trim().toLowerCase();
    if (!allowedServices.contains(rawService)) {
      rawService = 'unknown';
    }

    var rawIntent =
        (json['intent_category'] ?? 'unknown').toString().trim().toLowerCase();
    if (!allowedIntents.contains(rawIntent)) {
      rawIntent = 'unknown';
    }

    final rawConfidence = json['confidence_score'];
    double confidence = 0.0;
    if (rawConfidence is num) {
      confidence = rawConfidence.toDouble().clamp(0.0, 1.0);
    } else if (rawConfidence is String) {
      confidence =
          (double.tryParse(rawConfidence) ?? 0.0).clamp(0.0, 1.0);
    }

    // Strictly enforce safe fallback when outside the 6 services or low confidence.
    if (rawService == 'unknown' || confidence < minSupportedConfidence) {
      rawService = 'unknown';
      rawIntent = 'unknown';
    } else if (rawIntent == 'unknown') {
      rawIntent = 'procedures';
    }

    return GeminiVoiceIntentResult(
      transcript: sanitized.sanitizedText,
      detectedLanguage: normalizedLang,
      serviceId: rawService,
      intentCategory: rawIntent,
      confidenceScore: confidence,
      hadRedactedPersonalIds:
          hadRedactedPersonalIds || sanitized.hadRedactions,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'transcript': transcript,
        'detected_language': detectedLanguage,
        'service_id': serviceId,
        'intent_category': intentCategory,
        'confidence_score': confidenceScore,
      };
}

/// Service that sends a recorded audio clip (or typed text) in Twi, English, or
/// mixed Twi-English to the Google Gemini Flash API (`gemini-2.5-flash`) with a
/// strict JSON-only system prompt, while supporting offline fallback via
/// [BoundedIntentClassifier] and [KhayaAiService].
///
/// Enforces all architectural guardrails:
/// 1. Never hardcodes API keys (`GEMINI_API_KEY` read via `String.fromEnvironment`
///    or `.env` via [EnvConfig]).
/// 2. Always deletes temporary recorded audio files immediately inside a
///    `finally` block (AGENTS.md Rule 6).
/// 3. Strictly prohibits freeform government advice: returns ONLY the 5-key
///    JSON object (`transcript`, `detected_language`, `service_id`,
///    `intent_category`, `confidence_score`).
class GeminiVoiceIntentService {
  static const String defaultModel = 'gemini-2.5-flash';
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  static const int maxAudioFileSizeBytes = 25 * 1024 * 1024;
  static const Duration requestTimeout = Duration(seconds: 30);

  /// Strict system prompt forcing Gemini Flash to act solely as a bilingual
  /// speech transcriber and bounded intent classifier (ZERO freeform advice).
  static const String strictSystemPrompt = '''
You are the strict Speech-to-Text and Bounded Intent Classification engine for Akwaaba Assist (UPSA Final-Year Academic Prototype for Ghanaian public services).

CRITICAL RULES:
1. NEVER generate freeform government advice, fee figures, or instructions.
2. Listen to the user's audio (or read the user's text) in Twi (Akan), English, or mixed Twi-English (code-switching).
3. Return ONLY a valid JSON object matching this exact schema:
{
  "transcript": "<exact text of what the user said in Twi or English, with any personal ID numbers redacted as [REDACTED-ID]>",
  "detected_language": "twi" | "english",
  "service_id": "nhis" | "ghana_card" | "passport" | "dvla" | "ecg" | "ssnit" | "unknown",
  "intent_category": "procedures" | "documents" | "fees" | "centres" | "unknown",
  "confidence_score": 0.0 to 1.0
}
4. If the user's request is outside the 6 supported Ghanaian services (NHIS, NIA Ghana Card, Ghana Passport, DVLA, ECG, SSNIT) or your confidence is below 0.55, you MUST set "service_id": "unknown" and "intent_category": "unknown".
''';

  /// Strict JSON schema enforced via Gemini `generationConfig.responseSchema`.
  static const Map<String, dynamic> strictResponseSchema = <String, dynamic>{
    'type': 'OBJECT',
    'properties': <String, dynamic>{
      'transcript': <String, dynamic>{'type': 'STRING'},
      'detected_language': <String, dynamic>{
        'type': 'STRING',
        'enum': <String>['twi', 'english'],
      },
      'service_id': <String, dynamic>{
        'type': 'STRING',
        'enum': <String>[
          'nhis',
          'ghana_card',
          'passport',
          'dvla',
          'ecg',
          'ssnit',
          'unknown',
        ],
      },
      'intent_category': <String, dynamic>{
        'type': 'STRING',
        'enum': <String>[
          'procedures',
          'documents',
          'fees',
          'centres',
          'unknown',
        ],
      },
      'confidence_score': <String, dynamic>{'type': 'NUMBER'},
    },
    'required': <String>[
      'transcript',
      'detected_language',
      'service_id',
      'intent_category',
      'confidence_score',
    ],
  };

  static const String usageQuotaHiveKey = '__gemini_daily_usage_counter__';
  static const int defaultMaxDailyApiCalls = 100;
  static const int defaultMaxSessionApiCalls = 30;

  final http.Client _httpClient;
  final String? _overrideGeminiApiKeyForTesting;
  final BoundedIntentClassifier _localClassifier;
  final KhayaAiService? _khayaFallbackService;
  final String _model;
  final int maxDailyApiCalls;
  final int maxSessionApiCalls;

  int _sessionApiCallCount = 0;
  int _memoryDailyCallCount = 0;
  String _memoryUsageDay = _todayIsoDate();

  GeminiVoiceIntentService({
    http.Client? httpClient,
    String? overrideGeminiApiKeyForTesting,
    BoundedIntentClassifier? localClassifier,
    KhayaAiService? khayaFallbackService,
    String model = defaultModel,
    this.maxDailyApiCalls = defaultMaxDailyApiCalls,
    this.maxSessionApiCalls = defaultMaxSessionApiCalls,
  })  : _httpClient = httpClient ?? http.Client(),
        _overrideGeminiApiKeyForTesting = overrideGeminiApiKeyForTesting,
        _localClassifier = localClassifier ?? const BoundedIntentClassifier(),
        _khayaFallbackService = khayaFallbackService,
        _model = model;

  String get _apiKey =>
      (_overrideGeminiApiKeyForTesting ?? EnvConfig.geminiApiKey).trim();

  bool get isConfigured => _apiKey.isNotEmpty;

  /// Number of Gemini API calls made during the current app session.
  int get sessionApiCallCount => _sessionApiCallCount;

  /// Number of Gemini API calls made today (persisted locally in Hive).
  int get dailyApiCallCount => _readDailyApiCallCount();

  /// Remaining free-tier protected Gemini API calls for today.
  int get remainingDailyQuota =>
      (maxDailyApiCalls - dailyApiCallCount).clamp(0, maxDailyApiCalls);

  /// `true` when either the session cap or daily free-tier guard is reached.
  bool get isQuotaExceeded =>
      _sessionApiCallCount >= maxSessionApiCalls ||
      dailyApiCallCount >= maxDailyApiCalls;

  static String _todayIsoDate() {
    final now = DateTime.now().toUtc();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '${now.year}-$m-$d';
  }

  int _readDailyApiCallCount() {
    final today = _todayIsoDate();
    if (Hive.isBoxOpen(GuidanceRepository.hiveBoxName)) {
      try {
        final box = Hive.box<String>(GuidanceRepository.hiveBoxName);
        final raw = box.get(usageQuotaHiveKey);
        if (raw != null && raw.isNotEmpty) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          if (map['date'] == today) {
            return (map['count'] as num? ?? 0).toInt();
          }
          return 0;
        }
      } catch (_) {}
    }
    if (_memoryUsageDay != today) {
      _memoryUsageDay = today;
      _memoryDailyCallCount = 0;
    }
    return _memoryDailyCallCount;
  }

  Future<void> _recordApiCall() async {
    final today = _todayIsoDate();
    _sessionApiCallCount++;
    final updatedDaily = _readDailyApiCallCount() + 1;
    _memoryUsageDay = today;
    _memoryDailyCallCount = updatedDaily;

    if (Hive.isBoxOpen(GuidanceRepository.hiveBoxName)) {
      try {
        final box = Hive.box<String>(GuidanceRepository.hiveBoxName);
        await box.put(
          usageQuotaHiveKey,
          jsonEncode(<String, dynamic>{
            'date': today,
            'count': updatedDaily,
          }),
        );
      } catch (_) {}
    }
  }

  /// Analyzes a recorded voice clip (`audio/wav`, `audio/mp3`, `audio/aac`, etc.)
  /// in Twi, English, or mixed Twi-English and returns a strictly bounded
  /// [GeminiVoiceIntentResult].
  ///
  /// Always deletes `audioFile` in a `finally` block (AGENTS.md Rule 6).
  Future<GeminiVoiceIntentResult> analyzeAudioClip({
    required File audioFile,
    String preferredLanguageCode = AppLanguage.english,
    String mimeType = 'audio/wav',
  }) async {
    try {
      if (!await audioFile.exists()) {
        throw const FormatException('Recorded audio file does not exist.');
      }

      final length = await audioFile.length();
      if (length <= 0) {
        throw const FormatException('Recorded audio file is empty.');
      }
      if (length > maxAudioFileSizeBytes) {
        throw const FormatException(
          'Recorded audio file exceeds the 25 MB limit.',
        );
      }

      // If Gemini API key is configured, send multimodal audio inlineData to Gemini Flash.
      if (isConfigured) {
        final audioBytes = await audioFile.readAsBytes();
        final base64Audio = base64Encode(audioBytes);
        return await _callGeminiEndpoint(
          parts: <Map<String, dynamic>>[
            <String, dynamic>{
              'inline_data': <String, dynamic>{
                'mime_type': mimeType,
                'data': base64Audio,
              },
            },
            const <String, dynamic>{
              'text':
                  'Transcribe this audio (Twi, English, or mixed Twi-English) and classify it strictly into the 6 Ghanaian public services and 4 intents JSON schema.',
            },
          ],
        );
      }

      // Fallback to Khaya AI Unified v1 ASR + local BoundedIntentClassifier when Khaya is configured.
      final khayaFallback = _khayaFallbackService;
      if (khayaFallback != null && khayaFallback.isConfigured) {
        final transcript = await khayaFallback.transcribeAudio(
          audioFile: audioFile,
          languageCode: preferredLanguageCode,
          mimeType: mimeType,
        );
        return classifyTextOffline(
          transcript,
          preferredLanguageCode: preferredLanguageCode,
        );
      }

      throw const FormatException(
        'Neither GEMINI_API_KEY nor KHAYA_API_KEY is configured. Provide your key via .env or --dart-define, or use the Confirmation Gate text input.',
      );
    } finally {
      // AGENTS.md Rule 6: Unconditionally delete temporary audio file after transcription.
      await _safeDeleteFile(audioFile);
    }
  }

  /// Sends a typed or transcribed text query (in Twi, English, or mixed
  /// Twi-English) to Gemini Flash (or classifies deterministically offline when
  /// offline/unconfigured) and returns a strictly bounded [GeminiVoiceIntentResult].
  Future<GeminiVoiceIntentResult> analyzeTextQuery({
    required String queryText,
    String preferredLanguageCode = AppLanguage.english,
  }) async {
    final sanitized = PrivacySanitizer.sanitizeQuery(queryText);
    final cleaned = sanitized.sanitizedText.trim();
    if (cleaned.isEmpty) {
      return GeminiVoiceIntentResult(
        transcript: '',
        detectedLanguage:
            preferredLanguageCode == AppLanguage.twi ? 'twi' : 'english',
        serviceId: 'unknown',
        intentCategory: 'unknown',
        confidenceScore: 0.0,
        hadRedactedPersonalIds: sanitized.hadRedactions,
      );
    }

    if (isConfigured) {
      try {
        return await _callGeminiEndpoint(
          parts: <Map<String, dynamic>>[
            <String, dynamic>{
              'text':
                  'Classify this citizen query strictly into the bounded JSON schema without generating any freeform advice: "$cleaned"',
            },
          ],
          hadRedactedPersonalIds: sanitized.hadRedactions,
        );
      } catch (_) {
        // Gracefully fall back to deterministic local BoundedIntentClassifier when offline.
      }
    }

    return classifyTextOffline(
      cleaned,
      preferredLanguageCode: preferredLanguageCode,
      hadRedactedPersonalIds: sanitized.hadRedactions,
    );
  }

  /// Deterministic offline classifier producing the exact 5-field
  /// [GeminiVoiceIntentResult] contract (`transcript`, `detected_language`,
  /// `service_id`, `intent_category`, `confidence_score`).
  GeminiVoiceIntentResult classifyTextOffline(
    String rawText, {
    String preferredLanguageCode = AppLanguage.english,
    bool hadRedactedPersonalIds = false,
  }) {
    final sanitized = PrivacySanitizer.sanitizeQuery(rawText);
    final cleanText = sanitized.sanitizedText.trim();
    final detectedLang = _detectLanguageFromText(
      cleanText,
      preferredLanguageCode: preferredLanguageCode,
    );
    final match = _localClassifier.classify(
      cleanText,
      languageCode: detectedLang == 'twi' ? AppLanguage.twi : AppLanguage.english,
    );

    return GeminiVoiceIntentResult.fromJson(
      <String, dynamic>{
        'transcript': cleanText,
        'detected_language': detectedLang,
        'service_id': match.isSupported ? match.serviceId : 'unknown',
        'intent_category': match.isSupported ? match.intentId : 'unknown',
        'confidence_score': match.isSupported ? match.confidence : 0.0,
      },
      hadRedactedPersonalIds:
          hadRedactedPersonalIds || sanitized.hadRedactions || match.hadRedactedPersonalIds,
    );
  }

  Future<GeminiVoiceIntentResult> _callGeminiEndpoint({
    required List<Map<String, dynamic>> parts,
    bool hadRedactedPersonalIds = false,
  }) async {
    if (isQuotaExceeded) {
      throw GeminiQuotaExceededException(
        dailyCount: dailyApiCallCount,
        maxDaily: maxDailyApiCalls,
        sessionCount: _sessionApiCallCount,
        maxSession: maxSessionApiCalls,
      );
    }

    await _recordApiCall();

    final uri = Uri.parse('$geminiBaseUrl/$_model:generateContent');
    final requestBody = jsonEncode(<String, dynamic>{
      'system_instruction': <String, dynamic>{
        'parts': <Map<String, dynamic>>[
          const <String, dynamic>{'text': strictSystemPrompt},
        ],
      },
      'contents': <Map<String, dynamic>>[
        <String, dynamic>{
          'role': 'user',
          'parts': parts,
        },
      ],
      'generationConfig': <String, dynamic>{
        'temperature': 0.0,
        'responseMimeType': 'application/json',
        'responseSchema': strictResponseSchema,
      },
    });

    final response = await _httpClient
        .post(
          uri,
          headers: <String, String>{
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'x-goog-api-key': _apiKey,
          },
          body: requestBody,
        )
        .timeout(requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Gemini Flash request failed with HTTP ${response.statusCode}.',
      );
    }

    final decoded = jsonDecode(response.body);
    final jsonMap = _extractGeminiJsonPayload(decoded);
    return GeminiVoiceIntentResult.fromJson(
      jsonMap,
      hadRedactedPersonalIds: hadRedactedPersonalIds,
    );
  }

  static Map<String, dynamic> _extractGeminiJsonPayload(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      // Direct JSON object (or mock test response)
      if (decoded.containsKey('service_id') &&
          decoded.containsKey('intent_category')) {
        return decoded;
      }

      // Standard Gemini generateContent response envelope
      final candidates = decoded['candidates'];
      if (candidates is List && candidates.isNotEmpty) {
        final firstCandidate = candidates.first;
        if (firstCandidate is Map) {
          final content = firstCandidate['content'];
          if (content is Map) {
            final parts = content['parts'];
            if (parts is List && parts.isNotEmpty) {
              final firstPart = parts.first;
              if (firstPart is Map && firstPart['text'] != null) {
                var rawText = firstPart['text'].toString().trim();
                if (rawText.startsWith('```')) {
                  rawText = rawText
                      .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
                      .replaceFirst(RegExp(r'\s*```$'), '')
                      .trim();
                }
                final inner = jsonDecode(rawText);
                if (inner is Map<String, dynamic>) {
                  return inner;
                }
              }
            }
          }
        }
      }
    }
    throw const FormatException(
      'Gemini Flash response did not contain a valid JSON classification object.',
    );
  }

  static String _detectLanguageFromText(
    String text, {
    String preferredLanguageCode = AppLanguage.english,
  }) {
    final lower = text.toLowerCase();
    const twiMarkers = <String>[
      'ɔ',
      'ɛ',
      'mepɛ',
      'mepe',
      'sɛnea',
      'senea',
      'sɛn',
      'boɔ',
      'sika',
      'krataa',
      'nkrataa',
      'hefa',
      'adwumayɛbea',
      'apɔmuden',
      'ayaresa',
      'akwantu',
      'kanea',
      'stima',
      'pɛnsɛn',
      'foforɔ',
    ];
    for (final marker in twiMarkers) {
      if (lower.contains(marker)) {
        return 'twi';
      }
    }
    return preferredLanguageCode == AppLanguage.twi ? 'twi' : 'english';
  }

  static Future<void> _safeDeleteFile(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}

/// Thrown when the lightweight local Gemini usage quota guard is reached to
/// protect our free-tier budget during UPSA usability sessions.
class GeminiQuotaExceededException implements Exception {
  final int dailyCount;
  final int maxDaily;
  final int sessionCount;
  final int maxSession;

  const GeminiQuotaExceededException({
    required this.dailyCount,
    required this.maxDaily,
    required this.sessionCount,
    required this.maxSession,
  });

  @override
  String toString() =>
      'Local Gemini API free-tier quota guard reached (session: $sessionCount/$maxSession, daily: $dailyCount/$maxDaily). Offline browsing, Twi audio, and local text search remain available.';
}
