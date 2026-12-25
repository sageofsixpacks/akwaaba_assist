/// Cloud Firestore project configuration metadata for Akwaaba Assist.
///
/// Linked Google / Firebase Admin Account: `Yahyayakub006@gmail.com`
///
/// Architectural Rules Enforced (AGENTS.md):
/// - Rule 2 (Zero Authentication): The mobile client never uses `firebase_auth`
///   or requires citizen sign-in. Firestore access from the mobile app is
///   strictly public read-only against the `services` collection.
/// - Rule 3 (Bounded Scope): Only the 6 bounded Ghanaian public services
///   (`nhis`, `ghana_card`, `passport`, `dvla`, `ecg`, `ssnit`) across 4
///   canonical intents (`procedures`, `documents`, `fees`, `centres`) are
///   accepted during synchronization.
class FirebaseConfig {
  FirebaseConfig._();

  /// Linked Firebase project owner / administrator Google account.
  static const String adminEmail = 'Yahyayakub006@gmail.com';

  /// Canonical Firebase project ID for Akwaaba Assist (UPSA Final-Year Project).
  static const String projectId = 'akwaaba-assist-upsa';

  /// Primary Cloud Firestore collection storing curated 24-entry guidance documents
  /// (`service_id`, `intent_category`, `title_twi`, `title_en`, `steps_twi`,
  /// `steps_en`, `documents_twi`, `documents_en`, `indicative_fees`, `centres`,
  /// `official_source_url`, `last_verified_date`, `audio_twi_asset`).
  static const String serviceGuidanceCollection = 'service_guidance';

  /// Secondary Cloud Firestore collection storing the 6 `ServiceGuidance` documents.
  static const String servicesCollection = 'services';

  /// Optional granular guidance entries collection.
  static const String guidanceEntriesCollection = 'guidance_entries';

  /// Optional regional service centres directory collection.
  static const String serviceCentresCollection = 'service_centres';

  /// Anonymous usefulness/clarity feedback collection (1-5 rating + optional
  /// scrubbed comment; strictly zero name, phone number, or government IDs).
  static const String userFeedbackCollection = 'user_feedback';
}
