import 'dart:async';

import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/chat/chat_cubit.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_draft.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_message.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChatCubit', () {
    test(
      'reads messages in realtime and never exposes cached history offline',
      () async {
        final repository = _FakeChatRepository();
        final cubit = _createCubit(repository);
        await cubit.start();

        repository.messageEvents.add(
          ChatMessageBatch(messages: [_message], isFromCache: true),
        );
        await _flushEvents();
        expect(cubit.state.isOffline, isTrue);
        expect(cubit.state.messages, isEmpty);

        repository.messageEvents.add(
          ChatMessageBatch(messages: [_message], isFromCache: false),
        );
        await _flushEvents();
        expect(cubit.state.isOffline, isFalse);
        expect(cubit.state.messages.single.messageId, 'message-1');

        await cubit.close();
        await repository.close();
      },
    );

    test(
      'failed send retains draft and explicit retry reuses its key',
      () async {
        final repository = _FakeChatRepository()..failSends = true;
        final cubit = _createCubit(repository);
        await cubit.start();
        await cubit.updateDraft('سأكون متاحًا في الموعد.');
        final firstKey = repository.savedDraft!.idempotencyKey;

        await cubit.sendDraft();
        expect(cubit.state.draftText, 'سأكون متاحًا في الموعد.');
        expect(repository.savedDraft?.text, cubit.state.draftText);
        expect(repository.sendKeys, [firstKey]);

        repository.failSends = false;
        await cubit.sendDraft();
        expect(repository.sendKeys, [firstKey, firstKey]);
        expect(repository.savedDraft, isNull);
        expect(cubit.state.draftText, isEmpty);

        await cubit.close();
        await repository.close();
      },
    );

    test(
      'blocks sending before acceptance and after booking closure',
      () async {
        final pendingRepository = _FakeChatRepository();
        final pendingCubit = _createCubit(
          pendingRepository,
          status: BookingStatus.pending,
        );
        await pendingCubit.start();
        await pendingCubit.sendDraft();
        expect(pendingCubit.state.isAvailable, isFalse);
        expect(pendingRepository.watchCalls, 0);
        expect(pendingRepository.sendKeys, isEmpty);
        await pendingCubit.close();
        await pendingRepository.close();

        final rejectedRepository = _FakeChatRepository();
        final rejectedCubit = _createCubit(
          rejectedRepository,
          status: BookingStatus.rejected,
        );
        expect(rejectedCubit.state.isAvailable, isTrue);
        expect(rejectedCubit.state.isReadOnly, isTrue);
        await rejectedCubit.start();
        rejectedRepository.messageEvents.add(
          ChatMessageBatch(messages: [_message], isFromCache: false),
        );
        await _flushEvents();
        await rejectedCubit.updateDraft('لا يمكن تعديل المسودة بعد الرفض');
        await rejectedCubit.sendDraft();
        expect(rejectedCubit.state.isAvailable, isTrue);
        expect(rejectedCubit.state.isReadOnly, isTrue);
        expect(rejectedCubit.state.messages.single.messageId, 'message-1');
        expect(rejectedCubit.state.draftText, isEmpty);
        expect(rejectedRepository.watchCalls, 1);
        expect(rejectedRepository.sendKeys, isEmpty);
        await rejectedCubit.close();
        await rejectedRepository.close();

        final closedRepository = _FakeChatRepository();
        final closedCubit = _createCubit(
          closedRepository,
          status: BookingStatus.completed,
        );
        await closedCubit.start();
        await closedCubit.updateDraft('رسالة محفوظة');
        await closedCubit.sendDraft();
        expect(closedCubit.state.isReadOnly, isTrue);
        expect(closedRepository.sendKeys, isEmpty);
        await closedCubit.close();
        await closedRepository.close();
      },
    );

    test('rejects text above the 1000 character limit', () async {
      final repository = _FakeChatRepository();
      final cubit = _createCubit(repository);
      await cubit.start();
      await cubit.updateDraft('أ' * 1001);

      expect(cubit.state.draftText, isEmpty);
      expect(cubit.state.validationMessage, isNotNull);
      expect(repository.savedDraft, isNull);

      await cubit.close();
      await repository.close();
    });
  });
}

ChatCubit _createCubit(
  _FakeChatRepository repository, {
  BookingStatus status = BookingStatus.accepted,
}) => ChatCubit(
  repository: repository,
  ownerUid: 'firebase-user-1',
  bookingId: 'booking-1',
  bookingStatus: status,
);

Future<void> _flushEvents() async {
  await Future<void>.delayed(Duration.zero);
}

final _message = ChatMessage(
  messageId: 'message-1',
  senderRole: ChatSenderRole.provider,
  text: 'وصلت رسالتك',
  createdAt: DateTime.utc(2026, 12, 17, 10),
);

class _FakeChatRepository implements ChatRepository {
  final StreamController<ChatMessageBatch> messageEvents =
      StreamController<ChatMessageBatch>.broadcast(sync: true);
  ChatDraft? savedDraft;
  bool failSends = false;
  int watchCalls = 0;
  final List<String> sendKeys = [];

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) {
    watchCalls++;
    return messageEvents.stream;
  }

  @override
  Future<ChatDraft?> loadDraft({
    required String ownerUid,
    required String bookingId,
  }) async => savedDraft;

  @override
  Future<void> saveDraft({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  }) async {
    savedDraft = draft;
  }

  @override
  Future<void> clearDraft({
    required String ownerUid,
    required String bookingId,
    required String draftId,
  }) async {
    if (savedDraft?.draftId == draftId) savedDraft = null;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  }) async {
    sendKeys.add(idempotencyKey);
    if (failSends) throw StateError('Send failed');
    return _message;
  }

  Future<void> close() => messageEvents.close();
}
