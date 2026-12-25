/// Enforces AGENTS.md Rule 6 (Privacy & Trust):
/// "Never collect Ghana Card PINs, passport numbers, or personal IDs."
///
/// If a user accidentally speaks or types a Ghana Card PIN (`GHA-XXXXXXXXX-X`),
/// a Ghana Passport number (`G` followed by 7–8 digits), or a 10–13 digit
/// SSNIT/NHIS personal ID inside their query, this guard automatically scrubs
/// and redacts the sensitive identifier before any processing, caching, or API call.
class PrivacySanitizer {
  /// Matches Ghana Card PIN format e.g. `GHA-123456789-0` or `GHA 123456789 0`.
  static final RegExp _ghanaCardPinRegex = RegExp(
    r'\bGHA[-\s]?\d{9}[-\s]?[\dX]\b',
    caseSensitive: false,
  );

  /// Matches Ghana Biometric Passport number format e.g. `G0123456` or `G12345678`.
  static final RegExp _passportNumberRegex = RegExp(
    r'\bG\d{7,8}\b',
    caseSensitive: false,
  );

  /// Matches long personal ID sequences (8 to 15 consecutive digits, such as
  /// 10-digit NHIS numbers or 13-character SSNIT numbers) while preserving
  /// official 3–4 digit USSD codes (`*929#`, `*226#`, `*711*9#`) and fees (`350`).
  static final RegExp _longPersonalIdRegex = RegExp(
    r'\b\d{8,15}\b',
  );

  /// Scrubs any personal identifiers from [input] and returns a [SanitizedTextResult].
  static SanitizedTextResult sanitizeQuery(String input) {
    var sanitized = input;
    var redacted = false;

    if (_ghanaCardPinRegex.hasMatch(sanitized)) {
      sanitized = sanitized.replaceAll(_ghanaCardPinRegex, '[REDACTED-ID]');
      redacted = true;
    }
    if (_passportNumberRegex.hasMatch(sanitized)) {
      sanitized = sanitized.replaceAll(_passportNumberRegex, '[REDACTED-ID]');
      redacted = true;
    }
    if (_longPersonalIdRegex.hasMatch(sanitized)) {
      sanitized = sanitized.replaceAll(_longPersonalIdRegex, '[REDACTED-ID]');
      redacted = true;
    }

    return SanitizedTextResult(
      sanitizedText: sanitized.trim(),
      hadRedactions: redacted,
    );
  }
}

class SanitizedTextResult {
  final String sanitizedText;
  final bool hadRedactions;

  const SanitizedTextResult({
    required this.sanitizedText,
    required this.hadRedactions,
  });
}
