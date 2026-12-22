import '../domain/chat_draft.dart';
import '../domain/chat_message.dart';
import '../domain/chat_repository.dart';
import 'chat_draft_persistence.dart';
import 'chat_firestore_data_source.dart';
import 'chat_remote_data_source.dart';

class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl({
    required ChatMessageReadDataSource reader,
    required ChatMessageRemoteDataSource sender,
    required ChatDraftPersistence drafts,
  }) : _reader = reader,
       _sender = sender,
       _drafts = drafts;

  final ChatMessageReadDataSource _reader;
  final ChatMessageRemoteDataSource _sender;
  final ChatDraftPersistence _drafts;

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) =>
      _reader.watchMessages(bookingId);

  @override
  Future<ChatMessagePage> fetchMessagesPage({
    required String bookingId,
    int limit = 20,
    String? cursor,
  }) => _sender.fetchMessagesPage(
    bookingId: bookingId,
    limit: limit,
    cursor: cursor,
  );

  @override
  Future<ChatDraft?> loadDraft({
    required String ownerUid,
    required String bookingId,
  }) => _drafts.load(ownerUid: ownerUid, bookingId: bookingId);

  @override
  Future<void> saveDraft({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  }) => _drafts.save(ownerUid: ownerUid, bookingId: bookingId, draft: draft);

  @override
  Future<void> clearDraft({
    required String ownerUid,
    required String bookingId,
    required String draftId,
  }) => _drafts.delete(ownerUid: ownerUid, draftId: draftId);

  @override
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  }) => _sender.sendMessage(
    bookingId: bookingId,
    text: text,
    idempotencyKey: idempotencyKey,
  );
}
