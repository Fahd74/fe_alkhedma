import 'chat_draft.dart';
import 'chat_message.dart';

class ChatMessageBatch {
  const ChatMessageBatch({required this.messages, required this.isFromCache});

  final List<ChatMessage> messages;
  final bool isFromCache;
}

abstract interface class ChatRepository {
  Stream<ChatMessageBatch> watchMessages(String bookingId);

  Future<ChatDraft?> loadDraft({
    required String ownerUid,
    required String bookingId,
  });

  Future<void> saveDraft({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  });

  Future<void> clearDraft({
    required String ownerUid,
    required String bookingId,
    required String draftId,
  });

  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  });
}
