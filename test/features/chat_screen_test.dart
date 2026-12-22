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

  testWidgets('rejected booking displays history without a composer', (
    tester,
  ) async {
    final repository = _FakeChatRepository();
    final cubit = _createCubit(repository, status: BookingStatus.rejected);
    await cubit.start();
    repository.events.add(
      const ChatMessageBatch(messages: [], isFromCache: false),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.text('هذه المحادثة للقراءة فقط.'), findsOneWidget);
    expect(find.text('لا توجد رسائل بعد'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('إرسال الرسالة'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await repository.close();
  });
  testWidgets('load-older button fetches and shows older messages', (
    tester,
  ) async {
    _tallSurface(tester);
    final repository = _seededRepository();
    final cubit = await _startedWithLatest20(repository);
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(
      find.byKey(const ValueKey('chat-load-older-button')),
      findsOneWidget,
    );
    expect(find.text('عرض رسائل أقدم'), findsOneWidget);
    expect(find.text('رسالة 1'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('chat-load-older-button')));
    await tester.pump();
    await tester.pump();

    expect(find.text('رسالة 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-load-older-button')), findsNothing);
    expect(repository.fetchCalls.map((c) => c.cursor), [null, 'c1']);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('fewer than 20 messages shows no load-older button', (
    tester,
  ) async {
    _tallSurface(tester);
    final repository = _seededRepository();
    final cubit = _createCubit(repository);
    await cubit.start();
    repository.events.add(
      ChatMessageBatch(messages: _desc(5, 1), isFromCache: false),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.byKey(const ValueKey('chat-load-older-button')), findsNothing);
    expect(repository.fetchCalls, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('spinner shows while older page loads', (tester) async {
    _tallSurface(tester);
    final repository = _FakeChatRepository();
    final seed = Completer<ChatMessagePage>();
    repository.pageHandler = (limit, cursor) => cursor == null
        ? seed.future
        : Future.value(
            ChatMessagePage(
              messages: _desc(5, 1),
              nextCursor: null,
              hasMore: false,
            ),
          );
    final cubit = await _startedWithLatest20(repository);
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('chat-load-older-button')));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('chat-load-older-spinner')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('chat-load-older-button')), findsNothing);

    seed.complete(
      ChatMessagePage(messages: _desc(25, 6), nextCursor: 'c1', hasMore: true),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('chat-load-older-spinner')), findsNothing);
    expect(find.text('رسالة 1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('load-older error shows retry that succeeds', (tester) async {
    _tallSurface(tester);
    final repository = _FakeChatRepository();
    var pageAttempts = 0;
    repository.pageHandler = (limit, cursor) async {
      if (cursor == null) {
        return ChatMessagePage(
          messages: _desc(25, 6),
          nextCursor: 'c1',
          hasMore: true,
        );
      }
      pageAttempts++;
      if (pageAttempts == 1) throw StateError('network');
      return ChatMessagePage(
        messages: _desc(5, 1),
        nextCursor: null,
        hasMore: false,
      );
    };
    final cubit = await _startedWithLatest20(repository);
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('chat-load-older-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('تعذر تحميل الرسائل الأقدم.'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-load-older-retry')), findsOneWidget);
    expect(find.text('رسالة 6'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chat-load-older-retry')));
    await tester.pump();
    await tester.pump();
    expect(find.text('تعذر تحميل الرسائل الأقدم.'), findsNothing);
    expect(find.text('رسالة 1'), findsOneWidget);
    expect(repository.fetchCalls.map((c) => c.cursor), [null, 'c1', 'c1']);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('completed booking can load older without a composer', (
    tester,
  ) async {
    _tallSurface(tester);
    final repository = _seededRepository();
    final cubit = await _startedWithLatest20(
      repository,
      status: BookingStatus.completed,
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.byType(TextField), findsNothing);
    expect(
      find.byKey(const ValueKey('chat-load-older-button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('chat-load-older-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text('رسالة 1'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('offline shows no load-older trigger', (tester) async {
    _tallSurface(tester);
    final repository = _seededRepository();
    final cubit = _createCubit(repository);
    await cubit.start();
    repository.events.add(
      ChatMessageBatch(messages: _desc(25, 6), isFromCache: true),
    );
    await tester.pumpWidget(_app(cubit));
    await tester.pump();

    expect(find.text('المحادثة غير متاحة دون اتصال'), findsOneWidget);
    expect(find.byKey(const ValueKey('chat-load-older-button')), findsNothing);
    expect(repository.fetchCalls, isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    await repository.close();
  });

  testWidgets('scrolling to top triggers load and keeps position', (
    tester,
  ) async {
    final repository = _FakeChatRepository();
    final seed = Completer<ChatMessagePage>();
    repository.pageHandler = (limit, cursor) => cursor == null
        ? seed.future
        : Future.value(
            ChatMessagePage(
              messages: _desc(5, 1),
              nextCursor: null,
              hasMore: false,
            ),
          );
    final cubit = await _startedWithLatest20(repository);
    await tester.pumpWidget(_app(cubit));
    await tester.pump();
    expect(repository.fetchCalls, isEmpty);

    await tester.drag(find.byType(ListView), const Offset(0, 900));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repository.fetchCalls, isNotEmpty);
    expect(find.text('رسالة 6'), findsOneWidget);
    final before = tester.getTopLeft(find.text('رسالة 6')).dy;

    seed.complete(
      ChatMessagePage(messages: _desc(25, 6), nextCursor: 'c1', hasMore: true),
    );
    await tester.pump();
    await tester.pump();
    expect(cubit.state.messages, hasLength(25));
    expect(find.text('رسالة 6'), findsOneWidget);
    final after = tester.getTopLeft(find.text('رسالة 6')).dy;
    expect(after, closeTo(before, 1));

    await tester.pumpWidget(const SizedBox.shrink());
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

void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

ChatMessage _msg(int n) => ChatMessage(
  messageId: 'm${n.toString().padLeft(2, '0')}',
  senderRole: ChatSenderRole.provider,
  text: 'رسالة $n',
  createdAt: DateTime.utc(2026, 12, 17, 10).add(Duration(minutes: n)),
);

List<ChatMessage> _desc(int from, int to) => [
  for (var n = from; n >= to; n--) _msg(n),
];

_FakeChatRepository _seededRepository() {
  final repository = _FakeChatRepository();
  repository.pageHandler = (limit, cursor) async => cursor == null
      ? ChatMessagePage(messages: _desc(25, 6), nextCursor: 'c1', hasMore: true)
      : ChatMessagePage(
          messages: _desc(5, 1),
          nextCursor: null,
          hasMore: false,
        );
  return repository;
}

Future<ChatCubit> _startedWithLatest20(
  _FakeChatRepository repository, {
  BookingStatus status = BookingStatus.accepted,
}) async {
  final cubit = _createCubit(repository, status: status);
  await cubit.start();
  repository.events.add(
    ChatMessageBatch(messages: _desc(25, 6), isFromCache: false),
  );
  return cubit;
}

class _FakeChatRepository implements ChatRepository {
  final events = StreamController<ChatMessageBatch>.broadcast(sync: true);
  bool failSend = false;
  ChatDraft? draft;
  final List<({int limit, String? cursor})> fetchCalls = [];
  Future<ChatMessagePage> Function(int limit, String? cursor)? pageHandler;

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) => events.stream;

  @override
  Future<ChatMessagePage> fetchMessagesPage({
    required String bookingId,
    int limit = 20,
    String? cursor,
  }) {
    fetchCalls.add((limit: limit, cursor: cursor));
    final handler = pageHandler;
    if (handler != null) return handler(limit, cursor);
    return Future.value(
      const ChatMessagePage(messages: [], nextCursor: null, hasMore: false),
    );
  }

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
