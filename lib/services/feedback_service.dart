import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../config/firebase_config.dart';
import 'guidance_repository.dart';
import 'privacy_sanitizer.dart';

/// Immutable anonymous feedback payload for Cloud Firestore `user_feedback`.
///
/// Strictly enforces privacy (AGENTS.md Rule 2 & Rule 6):
/// - Contains ONLY a 1–5 usefulness/clarity rating, an optional short comment
///   (scrubbed via [PrivacySanitizer]), optional service context, language,
///   and timestamp.
/// - Contains NO name, NO phone number, NO email, and NO government ID fields.
@immutable
class AnonymousFeedbackEntry {
  final int rating;
  final String comment;
  final String? serviceId;
  final String languageCode;
  final String createdAtIso;

  const AnonymousFeedbackEntry({
    required this.rating,
    required this.comment,
    this.serviceId,
    required this.languageCode,
    required this.createdAtIso,
  });

  factory AnonymousFeedbackEntry.create({
    required int rating,
    String comment = '',
    String? serviceId,
    required String languageCode,
  }) {
    final clampedRating = rating.clamp(1, 5);
    final sanitizedComment =
        PrivacySanitizer.sanitizeQuery(comment.trim()).sanitizedText;
    return AnonymousFeedbackEntry(
      rating: clampedRating,
      comment: sanitizedComment.length > 300
          ? sanitizedComment.substring(0, 300)
          : sanitizedComment,
      serviceId: serviceId?.trim().isEmpty == true ? null : serviceId?.trim(),
      languageCode: languageCode,
      createdAtIso: DateTime.now().toUtc().toIso8601String(),
    );
  }

  factory AnonymousFeedbackEntry.fromJson(Map<String, dynamic> json) {
    return AnonymousFeedbackEntry(
      rating: (json['rating'] as num? ?? 5).toInt().clamp(1, 5),
      comment: (json['comment'] ?? '').toString(),
      serviceId: json['service_id']?.toString(),
      languageCode: (json['language_code'] ?? 'eng').toString(),
      createdAtIso: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'rating': rating,
        'comment': comment,
        if (serviceId != null) 'service_id': serviceId,
        'language_code': languageCode,
        'created_at': createdAtIso,
      };
}

/// Result of submitting anonymous feedback.
@immutable
class FeedbackSubmissionResult {
  final bool sentDirectlyToFirestore;
  final bool queuedOffline;
  final AnonymousFeedbackEntry entry;

  const FeedbackSubmissionResult({
    required this.sentDirectlyToFirestore,
    required this.queuedOffline,
    required this.entry,
  });
}

/// Submits optional anonymous 1–5 clarity/usefulness ratings to the Cloud
/// Firestore `user_feedback` collection (linked to `Yahyayakub006@gmail.com`)
/// when online, or queues them locally in Hive (`guidance_cache_box`) when
/// offline or unconfigured.
class AnonymousFeedbackService {
  static const String queuedFeedbackHiveKey = '__queued_anonymous_feedback__';

  final List<AnonymousFeedbackEntry> _memoryQueue = <AnonymousFeedbackEntry>[];

  /// Returns the current list of locally queued offline feedback entries.
  List<AnonymousFeedbackEntry> getQueuedOfflineFeedback() {
    if (Hive.isBoxOpen(GuidanceRepository.hiveBoxName)) {
      try {
        final box = Hive.box<String>(GuidanceRepository.hiveBoxName);
        final raw = box.get(queuedFeedbackHiveKey);
        if (raw != null && raw.isNotEmpty) {
          final decoded = jsonDecode(raw) as List<dynamic>;
          return decoded
              .map(
                (item) => AnonymousFeedbackEntry.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(growable: false);
        }
      } catch (_) {}
    }
    return List<AnonymousFeedbackEntry>.unmodifiable(_memoryQueue);
  }

  /// Submits an anonymous feedback entry to Firestore `user_feedback` if
  /// [isOnline] is true and Firebase is configured; otherwise queues locally.
  Future<FeedbackSubmissionResult> submitFeedback({
    required int rating,
    String comment = '',
    String? serviceId,
    required String languageCode,
    required bool isOnline,
    FirebaseFirestore? firestore,
  }) async {
    final entry = AnonymousFeedbackEntry.create(
      rating: rating,
      comment: comment,
      serviceId: serviceId,
      languageCode: languageCode,
    );

    if (isOnline) {
      try {
        final db = firestore ?? FirebaseFirestore.instance;
        await db
            .collection(FirebaseConfig.userFeedbackCollection)
            .add(entry.toJson())
            .timeout(const Duration(seconds: 6));
        return FeedbackSubmissionResult(
          sentDirectlyToFirestore: true,
          queuedOffline: false,
          entry: entry,
        );
      } catch (_) {
        // Fall through to offline local queue if Firestore is unconfigured or fails.
      }
    }

    await _enqueueLocally(entry);
    return FeedbackSubmissionResult(
      sentDirectlyToFirestore: false,
      queuedOffline: true,
      entry: entry,
    );
  }

  /// Attempts to upload any locally queued feedback entries to Cloud Firestore
  /// `user_feedback` when connectivity returns. Fails silently if offline.
  Future<int> flushQueuedFeedback({FirebaseFirestore? firestore}) async {
    final pending = getQueuedOfflineFeedback();
    if (pending.isEmpty) return 0;

    int uploaded = 0;
    final remaining = <AnonymousFeedbackEntry>[];

    try {
      final db = firestore ?? FirebaseFirestore.instance;
      for (final item in pending) {
        try {
          await db
              .collection(FirebaseConfig.userFeedbackCollection)
              .add(item.toJson())
              .timeout(const Duration(seconds: 6));
          uploaded++;
        } catch (_) {
          remaining.add(item);
        }
      }
    } catch (_) {
      return 0;
    }

    await _saveQueue(remaining);
    return uploaded;
  }

  Future<void> _enqueueLocally(AnonymousFeedbackEntry entry) async {
    final current = List<AnonymousFeedbackEntry>.from(getQueuedOfflineFeedback());
    current.add(entry);
    await _saveQueue(current);
  }

  Future<void> _saveQueue(List<AnonymousFeedbackEntry> items) async {
    _memoryQueue
      ..clear()
      ..addAll(items);

    if (Hive.isBoxOpen(GuidanceRepository.hiveBoxName)) {
      try {
        final box = Hive.box<String>(GuidanceRepository.hiveBoxName);
        await box.put(
          queuedFeedbackHiveKey,
          jsonEncode(items.map((e) => e.toJson()).toList()),
        );
      } catch (_) {}
    }
  }
}
