import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Secure environment and `.env` configuration loader for Akwaaba Assist.
///
/// Strictly enforces zero hardcoded secrets (AGENTS.md Rule 5):
/// - Reads `KHAYA_API_KEY` via `const String.fromEnvironment('KHAYA_API_KEY')`
///   with optional `.env` fallback.
/// - Reads `GEMINI_API_KEY` via `const String.fromEnvironment('GEMINI_API_KEY')`
///   or `.env` via `flutter_dotenv` (on Android/iOS) and local file fallback
///   without ever embedding keys in tracked source code.
class EnvConfig {
  EnvConfig._();

  static const String _dartDefineGeminiKey =
      String.fromEnvironment('GEMINI_API_KEY');
  static const String _dartDefineKhayaKey =
      String.fromEnvironment('KHAYA_API_KEY');

  static final Map<String, String> _dotEnvValues = <String, String>{};
  static bool _loaded = false;

  /// Loads key-value pairs from `.env` via `flutter_dotenv` (Android/iOS) or
  /// local filesystem (desktop/tests). Safe to call when `.env` is absent.
  static Future<void> loadDotEnv({String path = '.env'}) async {
    if (_loaded) return;
    _loaded = true;

    try {
      await dotenv.load(fileName: path);
      dotenv.env.forEach((key, value) {
        if (key.trim().isNotEmpty && value.trim().isNotEmpty) {
          _dotEnvValues[key.trim()] = value.trim();
        }
      });
      return;
    } catch (_) {
      // Fallback to direct file read in headless tests or when .env is not bundled.
    }

    try {
      final file = File(path);
      if (!await file.exists()) return;
      final lines = await file.readAsLines();
      parseDotEnvString(lines.join('\n'));
    } catch (_) {
      // Ignore filesystem errors on platforms where local .env file is absent.
    }
  }

  /// Parses raw `.env` content into memory without exposing secrets in logs.
  static void parseDotEnvString(String content) {
    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eqIndex = line.indexOf('=');
      if (eqIndex <= 0) continue;
      final key = line.substring(0, eqIndex).trim();
      var value = line.substring(eqIndex + 1).trim();
      if ((value.startsWith('"') && value.endsWith('"')) ||
          (value.startsWith("'") && value.endsWith("'"))) {
        value = value.substring(1, value.length - 1).trim();
      }
      if (key.isNotEmpty && value.isNotEmpty) {
        _dotEnvValues[key] = value;
      }
    }
  }

  /// Resolves `GEMINI_API_KEY` from `--dart-define=GEMINI_API_KEY=...` or `.env`.
  static String get geminiApiKey {
    if (_dartDefineGeminiKey.trim().isNotEmpty) {
      return _dartDefineGeminiKey.trim();
    }
    return (_dotEnvValues['GEMINI_API_KEY'] ?? '').trim();
  }

  /// Resolves `KHAYA_API_KEY` from `const String.fromEnvironment('KHAYA_API_KEY')`
  /// (AGENTS.md Rule 5) or `.env`.
  static String get khayaApiKey {
    if (_dartDefineKhayaKey.trim().isNotEmpty) {
      return _dartDefineKhayaKey.trim();
    }
    return (_dotEnvValues['KHAYA_API_KEY'] ?? '').trim();
  }
}
