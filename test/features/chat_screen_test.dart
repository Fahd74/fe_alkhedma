import 'dart:async';

import 'package:fe_alkhedma/features/booking/domain/booking_models.dart';
import 'package:fe_alkhedma/features/chat/chat_cubit.dart';
import 'package:fe_alkhedma/features/chat/chat_screen.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_draft.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_message.dart';
import 'package:fe_alkhedma/features/chat/domain/chat_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows loading and empty conversation states', (tester) async {
    final repository = _FakeChatRepository();
    final cubit = _createCubit(repository);
    await tester.pumpWidget(_app(cubit));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await cubit.start();
    repository.events.add(
      const ChatMessageBatch(messages: [], isFromCache: false),
    );
    await tester.pump();
    expect(find.text('لا توجد رسائل بعد'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.attach_file), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await repository.close();
  });

  testWidgets('renders realtime messages and preserves a failed draft', (
    tester,
  ) async {
    final repository = _FakeChatRepository()..failSend = true;
    final cubit = _createCubit(repository);
    await cubit.start();
    repository.events.add(
      ChatMessageBatch(messages: [_message], isFromCache: false),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();
    expect(find.text('تم استلام رسالتك'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'رسالة جديدة');
    await tester.pump();
    await tester.tap(find.byTooltip('إرسال الرسالة'));
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
    expect(
      (tester.widget<TextField>(find.byType(TextField))).controller!.text,
      'رسالة جديدة',
    );
    expect(find.text('تعذر إتمام العملية.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await repository.close();
  });

  testWidgets('closed booking keeps history read-only', (tester) async {
    final repository = _FakeChatRepository();
    final cubit = _createCubit(repository, status: BookingStatus.completed);
    await cubit.start();
    repository.events.add(
      const ChatMessageBatch(messages: [], isFromCache: false),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.text('هذه المحادثة للقراءة فقط.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('إرسال الرسالة'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await repository.close();
  });
}

Widget _app(ChatCubit cubit) => MaterialApp(
  home: ChatConversationScreen(
    cubit: cubit,
    otherPartyName: 'أحمد محمد',
    currentRole: ChatSenderRole.customer,
  ),
);

ChatCubit _createCubit(
  _FakeChatRepository repository, {
  BookingStatus status = BookingStatus.accepted,
}) => ChatCubit(
  repository: repository,
  ownerUid: 'user-1',
  bookingId: 'booking-1',
  bookingStatus: status,
);

final _message = ChatMessage(
  messageId: 'message-1',
  senderRole: ChatSenderRole.provider,
  text: 'تم استلام رسالتك',
  createdAt: DateTime.utc(2026, 12, 17, 10),
);

class _FakeChatRepository implements ChatRepository {
  final events = StreamController<ChatMessageBatch>.broadcast(sync: true);
  bool failSend = false;
  ChatDraft? draft;

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) => events.stream;

  @override
  Future<ChatMessagePage> fetchMessagesPage({
    required String bookingId,
    int limit = 20,
    String? cursor,
  }) async => const ChatMessagePage(
    messages: [],
    nextCursor: null,
    hasMore: false,
  );

  @override
  Future<ChatDraft?> loadDraft({
    required String ownerUid,
    required String bookingId,
  }) async => draft;

  @override
  Future<void> saveDraft({
    required String ownerUid,
    required String bookingId,
    required ChatDraft draft,
  }) async {
    this.draft = draft;
  }

  @override
  Future<void> clearDraft({
    required String ownerUid,
    required String bookingId,
    required String draftId,
  }) async {
    draft = null;
  }

  @override
  Future<ChatMessage> sendMessage({
    required String bookingId,
    required String text,
    required String idempotencyKey,
  }) async {
    if (failSend) throw StateError('network failed');
    return _message;
  }

  Future<void> close() => events.close();
}
