import 'dart:convert';

import '../../../core/storage/encrypted_storage_service.dart';
import '../domain/chat_draft.dart';

abstract interface class ChatDraftPersistence {
  Future<ChatDraft?> load({
    required String ownerUid,
    required String bookingId,
  });

  Future<void> save({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  });

  Future<void> delete({required String ownerUid, required String draftId});
}

class EncryptedChatDraftPersistence implements ChatDraftPersistence {
  const EncryptedChatDraftPersistence(this._storage);

  final EncryptedStorageService _storage;

  @override
  Future<ChatDraft?> load({
    required String ownerUid,
    required String bookingId,
  }) async {
    for (final entry in await _storage.getDraftsForOwner(ownerUid)) {
      if (entry.featureType != 'chat' ||
          entry.operationType != 'sendMessage' ||
          entry.targetId != bookingId) {
        continue;
      }
      final payload = jsonDecode(entry.payloadJson);
      if (payload is! Map ||
          payload['text'] is! String ||
          (payload['text'] as String).isEmpty ||
          (payload['text'] as String).length > 1000 ||
          payload['idempotencyKey'] is! String) {
        continue;
      }
      return ChatDraft(
        draftId: entry.draftId,
        text: payload['text'] as String,
        idempotencyKey: payload['idempotencyKey'] as String,
      );
    }
    return null;
  }

  @override
  Future<void> save({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  }) => _storage.upsertDraft(
    ownerUid: ownerUid,
    draftId: draft.draftId,
    featureType: 'chat',
    operationType: 'sendMessage',
    targetId: bookingId,
    payload: {'text': draft.text, 'idempotencyKey': draft.idempotencyKey},
    createdAt: DateTime.now().toUtc(),
    updatedAt: DateTime.now().toUtc(),
  );

  @override
  Future<void> delete({required String ownerUid, required String draftId}) =>
      _storage.deleteDraft(ownerUid: ownerUid, draftId: draftId);
}
