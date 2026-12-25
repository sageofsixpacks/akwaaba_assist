import 'app_language.dart';
import 'guidance_entry.dart';
import 'public_service_model.dart';

/// Represents the classification and match result for a user voice or text query.
class QueryResolutionResult {
  final String originalQuery;
  final String normalizedQuery;
  final String languageCode;
  final PublicServiceModel? matchedService;
  final GuidanceIntent? matchedIntent;
  final GuidanceEntry? matchedEntry;
  final double confidence;
  final bool hadRedactedPersonalIds;

  const QueryResolutionResult({
    required this.originalQuery,
    required this.normalizedQuery,
    required this.languageCode,
    this.matchedService,
    this.matchedIntent,
    this.matchedEntry,
    required this.confidence,
    this.hadRedactedPersonalIds = false,
  });

  bool get isBoundedMatch =>
      matchedService != null && matchedIntent != null && matchedEntry != null;
}
