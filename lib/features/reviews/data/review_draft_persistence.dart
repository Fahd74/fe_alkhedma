import 'dart:convert';

import '../../../core/storage/encrypted_storage_service.dart';
import '../domain/review_draft.dart';

abstract interface class ReviewDraftPersistence {
  Future<ReviewDraft?> load({
    required String ownerUid,
    required String targetId,
    required bool isReply,
  });

  Future<void> save({
    required String ownerUid,
    required String targetId,
    required bool isReply,
    required ReviewDraft draft,
  });

  Future<void> delete({required String ownerUid, required String draftId});
}

class EncryptedReviewDraftPersistence implements ReviewDraftPersistence {
  const EncryptedReviewDraftPersistence(this._storage);

  final EncryptedStorageService _storage;

  @override
  Future<ReviewDraft?> load({
    required String ownerUid,
    required String targetId,
    required bool isReply,
  }) async {
    final operationType = isReply ? 'providerReply' : 'submitReview';
    for (final entry in await _storage.getDraftsForOwner(ownerUid)) {
      if (entry.featureType != 'reviews' ||
          entry.operationType != operationType ||
          entry.targetId != targetId) {
        continue;
      }
      final payload = jsonDecode(entry.payloadJson);
      if (payload is! Map || payload['idempotencyKey'] is! String) {
        continue;
      }
      final rating = payload['rating'] is int ? payload['rating'] as int : null;
      final comment = payload['comment'] is String
          ? payload['comment'] as String
          : '';
      final replyText = payload['replyText'] is String
          ? payload['replyText'] as String
          : '';
      if (!isReply && rating == null && comment.isEmpty) continue;
      if (isReply && replyText.isEmpty) continue;
      return ReviewDraft(
        draftId: entry.draftId,
        rating: rating,
        comment: comment,
        replyText: replyText,
        idempotencyKey: payload['idempotencyKey'] as String,
        // Legacy rows have unknown attempt time: require reconciliation.
        firstAttemptAt:
            payload.containsKey('firstAttemptAt') &&
                payload['firstAttemptAt'] == null
            ? null
            : DateTime.tryParse(payload['firstAttemptAt']?.toString() ?? '') ??
                  DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    }
    return null;
  }

  @override
  Future<void> save({
    required String ownerUid,
    required String targetId,
    required bool isReply,
    required ReviewDraft draft,
  }) => _storage.upsertDraft(
    ownerUid: ownerUid,
    draftId: draft.draftId,
    featureType: 'reviews',
    operationType: isReply ? 'providerReply' : 'submitReview',
    targetId: targetId,
    payload: {
      'rating': draft.rating,
      'comment': draft.comment,
      'replyText': draft.replyText,
      'idempotencyKey': draft.idempotencyKey,
      'firstAttemptAt': draft.firstAttemptAt?.toIso8601String(),
    },
    createdAt: DateTime.now().toUtc(),
    updatedAt: DateTime.now().toUtc(),
  );

  @override
  Future<void> delete({required String ownerUid, required String draftId}) =>
      _storage.deleteDraft(ownerUid: ownerUid, draftId: draftId);
}
