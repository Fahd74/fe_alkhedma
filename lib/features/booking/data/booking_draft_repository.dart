import 'dart:convert';

import '../../../core/storage/encrypted_storage_service.dart';
import '../domain/booking_request.dart';

class StoredBookingDraft {
  const StoredBookingDraft({required this.draftId, required this.draft});

  final String draftId;
  final BookingRequestDraft draft;
}

abstract interface class BookingDraftPersistence {
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  });

  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  });

  Future<void> delete({required String ownerUid, required String draftId});
}

/// Keeps app startup alive when encrypted local storage cannot initialize.
/// Draft actions fail explicitly instead of falling back to plaintext storage.
class UnavailableBookingDraftPersistence implements BookingDraftPersistence {
  const UnavailableBookingDraftPersistence();

  static const _message = 'التخزين المحلي المشفر غير متاح حاليًا.';

  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) => Future<void>.error(StateError(_message));

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) => Future<StoredBookingDraft?>.error(StateError(_message));

  @override
  Future<void> delete({required String ownerUid, required String draftId}) =>
      Future<void>.error(StateError(_message));
}

class EncryptedBookingDraftPersistence implements BookingDraftPersistence {
  const EncryptedBookingDraftPersistence(this._storage);

  final EncryptedStorageService _storage;

  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) => _storage.upsertDraft(
    ownerUid: ownerUid,
    draftId: draftId,
    featureType: 'booking',
    operationType: 'create',
    targetId: draft.providerId,
    payload: draft.toJson(),
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) async {
    final drafts = await _storage.getDraftsForOwner(ownerUid);
    for (final entry in drafts) {
      if (entry.featureType != 'booking' ||
          entry.operationType != 'create' ||
          entry.targetId != providerId) {
        continue;
      }
      final payload = jsonDecode(entry.payloadJson);
      if (payload is! Map) continue;
      return StoredBookingDraft(
        draftId: entry.draftId,
        draft: BookingRequestDraft.fromJson(Map<String, dynamic>.from(payload)),
      );
    }
    return null;
  }

  @override
  Future<void> delete({required String ownerUid, required String draftId}) =>
      _storage.deleteDraft(ownerUid: ownerUid, draftId: draftId);
}
