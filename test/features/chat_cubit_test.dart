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

    test('keeps rejected chat history readable and read-only', () async {
      final rejectedRepository = _FakeChatRepository();
      final rejectedCubit = _createCubit(
        rejectedRepository,
        status: BookingStatus.rejected,
      );
      await rejectedCubit.start();
      rejectedRepository.messageEvents.add(
        ChatMessageBatch(messages: [_message], isFromCache: false),
      );
      await _flushEvents();
      await rejectedCubit.updateDraft('رسالة لن يتم إرسالها');
      await rejectedCubit.sendDraft();

      expect(rejectedCubit.state.isAvailable, isTrue);
      expect(rejectedCubit.state.isReadOnly, isTrue);
      expect(rejectedCubit.state.messages.single.messageId, 'message-1');
      expect(rejectedCubit.state.draftText, isEmpty);
      expect(rejectedRepository.watchCalls, 1);
      expect(rejectedRepository.sendKeys, isEmpty);
      await rejectedCubit.close();
      await rejectedRepository.close();
    });

    test(
      'keeps loaded messages when booking status changes to rejected',
      () async {
        final repository = _FakeChatRepository();
        final cubit = _createCubit(repository);
        await cubit.start();
        repository.messageEvents.add(
          ChatMessageBatch(messages: [_message], isFromCache: false),
        );
        await _flushEvents();

        await cubit.updateBookingStatus(BookingStatus.rejected);
        await cubit.updateDraft('رسالة لن يتم إرسالها');
        await cubit.sendDraft();

        expect(cubit.state.isAvailable, isTrue);
        expect(cubit.state.isReadOnly, isTrue);
        expect(cubit.state.messages.single.messageId, 'message-1');
        expect(cubit.state.draftText, isEmpty);
        expect(repository.watchCalls, 1);
        expect(repository.sendKeys, isEmpty);
        await cubit.close();
        await repository.close();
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
    group('loadOlderMessages', () {
      test('seeds cursor from first API page, merges older page deduped and '
          'sorted, second load reuses cursor without re-seeding', () async {
        final repository = _FakeChatRepository();
        repository.pageHandler = (limit, cursor) async => switch (cursor) {
          null => ChatMessagePage(
            messages: _desc(25, 6),
            nextCursor: 'c1',
            hasMore: true,
          ),
          'c1' => ChatMessagePage(
            messages: _desc(6, 2),
            nextCursor: 'c2',
            hasMore: true,
          ),
          _ => ChatMessagePage(
            messages: [_msg(1)],
            nextCursor: null,
            hasMore: false,
          ),
        };
        final cubit = await _startedWithLatest20(repository);
        expect(cubit.state.hasMoreOlder, isTrue);
        expect(cubit.state.messages, hasLength(20));

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [null, 'c1']);
        expect(repository.fetchCalls.map((c) => c.limit), [20, 20]);
        expect(cubit.state.messages, hasLength(24));
        expect(cubit.state.messages.first.messageId, 'm25');
        expect(cubit.state.messages.last.messageId, 'm02');
        expect(cubit.state.hasMoreOlder, isTrue);
        expect(cubit.state.isLoadingOlder, isFalse);
        expect(cubit.state.loadOlderError, isNull);
        final ids = cubit.state.messages.map((m) => m.messageId).toList();
        expect(ids.toSet(), hasLength(ids.length));

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [null, 'c1', 'c2']);
        expect(cubit.state.messages, hasLength(25));
        expect(cubit.state.messages.last.messageId, 'm01');
        expect(cubit.state.hasMoreOlder, isFalse);

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls, hasLength(3));

        await cubit.close();
        await repository.close();
      });

      test('exactly 20 messages: seed hasMore false ends pagination', () async {
        final repository = _FakeChatRepository();
        repository.pageHandler = (limit, cursor) async => ChatMessagePage(
          messages: _desc(25, 6),
          nextCursor: null,
          hasMore: false,
        );
        final cubit = await _startedWithLatest20(repository);

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls, hasLength(1));
        expect(cubit.state.hasMoreOlder, isFalse);
        expect(cubit.state.messages, hasLength(20));
        expect(cubit.state.loadOlderError, isNull);

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls, hasLength(1));
        await cubit.close();
        await repository.close();
      });

      test('fewer than 20 messages never fetches older', () async {
        final repository = _FakeChatRepository();
        final cubit = _createCubit(repository);
        await cubit.start();
        repository.messageEvents.add(
          ChatMessageBatch(messages: _desc(5, 1), isFromCache: false),
        );
        await _flushEvents();
        expect(cubit.state.hasMoreOlder, isFalse);

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls, isEmpty);
        await cubit.close();
        await repository.close();
      });

      test('concurrent calls run a single seed+page chain', () async {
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

        final first = cubit.loadOlderMessages();
        final second = cubit.loadOlderMessages();
        expect(repository.fetchCalls, hasLength(1));
        expect(cubit.state.isLoadingOlder, isTrue);

        seed.complete(
          ChatMessagePage(
            messages: _desc(25, 6),
            nextCursor: 'c1',
            hasMore: true,
          ),
        );
        await Future.wait([first, second]);
        expect(repository.fetchCalls, hasLength(2));
        expect(cubit.state.messages, hasLength(25));
        expect(cubit.state.isLoadingOlder, isFalse);
        await cubit.close();
        await repository.close();
      });

      test('seed failure keeps messages and retry re-seeds', () async {
        final repository = _FakeChatRepository();
        var seedAttempts = 0;
        repository.pageHandler = (limit, cursor) async {
          if (cursor == null) {
            seedAttempts++;
            if (seedAttempts == 1) throw StateError('network');
            return ChatMessagePage(
              messages: _desc(25, 6),
              nextCursor: 'c1',
              hasMore: true,
            );
          }
          return ChatMessagePage(
            messages: _desc(5, 1),
            nextCursor: null,
            hasMore: false,
          );
        };
        final cubit = await _startedWithLatest20(repository);

        await cubit.loadOlderMessages();
        expect(cubit.state.loadOlderError, isNotNull);
        expect(cubit.state.isLoadingOlder, isFalse);
        expect(cubit.state.hasMoreOlder, isTrue);
        expect(cubit.state.messages, hasLength(20));

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [null, null, 'c1']);
        expect(cubit.state.messages, hasLength(25));
        expect(cubit.state.loadOlderError, isNull);
        await cubit.close();
        await repository.close();
      });

      test(
        'page failure keeps cursor and retry reuses it without re-seed',
        () async {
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

          await cubit.loadOlderMessages();
          expect(cubit.state.loadOlderError, isNotNull);
          expect(cubit.state.messages, hasLength(20));
          expect(cubit.state.hasMoreOlder, isTrue);

          await cubit.loadOlderMessages();
          expect(repository.fetchCalls.map((c) => c.cursor), [
            null,
            'c1',
            'c1',
          ]);
          expect(cubit.state.messages, hasLength(25));
          expect(cubit.state.loadOlderError, isNull);
          await cubit.close();
          await repository.close();
        },
      );

      test('malformed pages error without advancing the cursor', () async {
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
          return switch (pageAttempts) {
            1 => const ChatMessagePage(
              messages: [],
              nextCursor: 'cX',
              hasMore: true,
            ),
            2 => ChatMessagePage(
              messages: _desc(5, 1),
              nextCursor: null,
              hasMore: true,
            ),
            _ => ChatMessagePage(
              messages: _desc(5, 1),
              nextCursor: null,
              hasMore: false,
            ),
          };
        };
        final cubit = await _startedWithLatest20(repository);

        await cubit.loadOlderMessages();
        expect(cubit.state.loadOlderError, isNotNull);
        expect(cubit.state.messages, hasLength(20));

        await cubit.loadOlderMessages();
        expect(cubit.state.loadOlderError, isNotNull);
        expect(cubit.state.messages, hasLength(20));

        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [
          null,
          'c1',
          'c1',
          'c1',
        ]);
        expect(cubit.state.messages, hasLength(25));
        expect(cubit.state.hasMoreOlder, isFalse);
        await cubit.close();
        await repository.close();
      });

      test('malformed seed errors and retry re-seeds', () async {
        final repository = _FakeChatRepository();
        var seedAttempts = 0;
        repository.pageHandler = (limit, cursor) async {
          if (cursor == null) {
            seedAttempts++;
            return switch (seedAttempts) {
              1 => ChatMessagePage(
                messages: _desc(25, 6),
                nextCursor: null,
                hasMore: true,
              ),
              2 => const ChatMessagePage(
                messages: [],
                nextCursor: 'c1',
                hasMore: true,
              ),
              _ => ChatMessagePage(
                messages: _desc(25, 6),
                nextCursor: 'c1',
                hasMore: true,
              ),
            };
          }
          return ChatMessagePage(
            messages: _desc(5, 1),
            nextCursor: null,
            hasMore: false,
          );
        };
        final cubit = await _startedWithLatest20(repository);

        await cubit.loadOlderMessages();
        expect(cubit.state.loadOlderError, isNotNull);
        await cubit.loadOlderMessages();
        expect(cubit.state.loadOlderError, isNotNull);
        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [
          null,
          null,
          null,
          'c1',
        ]);
        expect(cubit.state.messages, hasLength(25));
        await cubit.close();
        await repository.close();
      });

      test(
        'new realtime message after older load merges without loss',
        () async {
          final repository = _seededRepository();
          final cubit = await _startedWithLatest20(repository);
          await cubit.loadOlderMessages();
          expect(cubit.state.messages, hasLength(25));

          repository.messageEvents.add(
            ChatMessageBatch(messages: _desc(26, 7), isFromCache: false),
          );
          await _flushEvents();
          expect(cubit.state.messages, hasLength(26));
          expect(cubit.state.messages.first.messageId, 'm26');
          expect(cubit.state.messages.last.messageId, 'm01');
          await cubit.close();
          await repository.close();
        },
      );

      test('offline clears map and cursor, reconnect re-seeds', () async {
        final repository = _seededRepository();
        final cubit = await _startedWithLatest20(repository);
        await cubit.loadOlderMessages();
        expect(cubit.state.messages, hasLength(25));

        repository.messageEvents.add(
          ChatMessageBatch(messages: _desc(25, 6), isFromCache: true),
        );
        await _flushEvents();
        expect(cubit.state.isOffline, isTrue);
        expect(cubit.state.messages, isEmpty);
        expect(cubit.state.hasMoreOlder, isFalse);

        final callsBefore = repository.fetchCalls.length;
        await cubit.loadOlderMessages();
        expect(repository.fetchCalls, hasLength(callsBefore));

        repository.messageEvents.add(
          ChatMessageBatch(messages: _desc(25, 6), isFromCache: false),
        );
        await _flushEvents();
        expect(cubit.state.hasMoreOlder, isTrue);
        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.last.cursor, 'c1');
        expect(repository.fetchCalls.map((c) => c.cursor), [
          null,
          'c1',
          null,
          'c1',
        ]);
        expect(cubit.state.messages, hasLength(25));
        await cubit.close();
        await repository.close();
      });

      test('offline during fetch discards the late result', () async {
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

        final loading = cubit.loadOlderMessages();
        repository.messageEvents.add(
          const ChatMessageBatch(messages: [], isFromCache: true),
        );
        await _flushEvents();
        seed.complete(
          ChatMessagePage(
            messages: _desc(25, 6),
            nextCursor: 'c1',
            hasMore: true,
          ),
        );
        await loading;
        expect(repository.fetchCalls, hasLength(1));
        expect(cubit.state.isOffline, isTrue);
        expect(cubit.state.messages, isEmpty);
        expect(cubit.state.isLoadingOlder, isFalse);
        await cubit.close();
        await repository.close();
      });

      test(
        'pending cannot fetch; terminal histories remain readable',
        () async {
          final pendingRepository = _seededRepository();
          final pendingCubit = _createCubit(
            pendingRepository,
            status: BookingStatus.pending,
          );
          await pendingCubit.start();
          await pendingCubit.loadOlderMessages();
          expect(pendingCubit.state.isAvailable, isFalse);
          expect(pendingRepository.fetchCalls, isEmpty);
          await pendingCubit.close();
          await pendingRepository.close();

          for (final status in [
            BookingStatus.completed,
            BookingStatus.cancelled,
            BookingStatus.rejected,
          ]) {
            final repository = _seededRepository();
            final cubit = await _startedWithLatest20(
              repository,
              status: status,
            );
            await cubit.loadOlderMessages();
            expect(cubit.state.isReadOnly, isTrue, reason: '$status');
            expect(cubit.state.messages, hasLength(25), reason: '$status');
            await cubit.close();
            await repository.close();
          }
        },
      );

      test(
        'transition to rejected during fetch keeps readable history',
        () async {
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

          final loading = cubit.loadOlderMessages();
          await cubit.updateBookingStatus(BookingStatus.rejected);
          seed.complete(
            ChatMessagePage(
              messages: _desc(25, 6),
              nextCursor: 'c1',
              hasMore: true,
            ),
          );
          await loading;
          expect(repository.fetchCalls.map((call) => call.cursor), [
            null,
            'c1',
          ]);
          expect(cubit.state.isAvailable, isTrue);
          expect(cubit.state.isReadOnly, isTrue);
          expect(cubit.state.messages, hasLength(25));
          expect(cubit.state.hasMoreOlder, isFalse);
          expect(cubit.state.isLoadingOlder, isFalse);
          await cubit.close();
          await repository.close();
        },
      );

      test('transition to completed during fetch still completes', () async {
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

        final loading = cubit.loadOlderMessages();
        await cubit.updateBookingStatus(BookingStatus.completed);
        seed.complete(
          ChatMessagePage(
            messages: _desc(25, 6),
            nextCursor: 'c1',
            hasMore: true,
          ),
        );
        await loading;
        expect(cubit.state.isReadOnly, isTrue);
        expect(cubit.state.messages, hasLength(25));
        await cubit.close();
        await repository.close();
      });

      test('retry resets pagination and re-seeds', () async {
        final repository = _seededRepository();
        final cubit = await _startedWithLatest20(repository);
        await cubit.loadOlderMessages();
        expect(cubit.state.messages, hasLength(25));

        await cubit.retry();
        expect(cubit.state.messages, isEmpty);
        expect(cubit.state.hasMoreOlder, isFalse);
        repository.messageEvents.add(
          ChatMessageBatch(messages: _desc(25, 6), isFromCache: false),
        );
        await _flushEvents();
        await cubit.loadOlderMessages();
        expect(repository.fetchCalls.map((c) => c.cursor), [
          null,
          'c1',
          null,
          'c1',
        ]);
        expect(cubit.state.messages, hasLength(25));
        await cubit.close();
        await repository.close();
      });

      test(
        'window shrinking below a page clears a stale load-older error',
        () async {
          final repository = _FakeChatRepository();
          repository.pageHandler = (limit, cursor) async =>
              throw StateError('network');
          final cubit = await _startedWithLatest20(repository);
          await cubit.loadOlderMessages();
          expect(cubit.state.loadOlderError, isNotNull);
          expect(cubit.state.hasMoreOlder, isTrue);

          repository.messageEvents.add(
            ChatMessageBatch(messages: _desc(5, 1), isFromCache: false),
          );
          await _flushEvents();
          expect(cubit.state.hasMoreOlder, isFalse);
          expect(cubit.state.loadOlderError, isNull);
          await cubit.close();
          await repository.close();
        },
      );

      test('retry during fetch discards the late result', () async {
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

        final loading = cubit.loadOlderMessages();
        await cubit.retry();
        seed.complete(
          ChatMessagePage(
            messages: _desc(25, 6),
            nextCursor: 'c1',
            hasMore: true,
          ),
        );
        await loading;
        expect(repository.fetchCalls, hasLength(1));
        expect(cubit.state.messages, isEmpty);
        expect(cubit.state.isLoadingOlder, isFalse);
        await cubit.close();
        await repository.close();
      });

      test('sorts equal timestamps by messageId descending', () async {
        final repository = _FakeChatRepository();
        final at = DateTime.utc(2026, 12, 17, 9);
        ChatMessage tied(String id) => ChatMessage(
          messageId: id,
          senderRole: ChatSenderRole.provider,
          text: id,
          createdAt: at,
        );
        repository.pageHandler = (limit, cursor) async => cursor == null
            ? ChatMessagePage(
                messages: _desc(25, 6),
                nextCursor: 'c1',
                hasMore: true,
              )
            : ChatMessagePage(
                messages: [tied('a-old'), tied('b-old')],
                nextCursor: null,
                hasMore: false,
              );
        final cubit = await _startedWithLatest20(repository);
        await cubit.loadOlderMessages();
        expect(cubit.state.messages.sublist(20).map((m) => m.messageId), [
          'b-old',
          'a-old',
        ]);
        await cubit.close();
        await repository.close();
      });
    });

    test(
      'malformed listener event keeps displayed messages with banner',
      () async {
        final repository = _FakeChatRepository();
        final cubit = _createCubit(repository);
        await cubit.start();
        repository.messageEvents.add(
          ChatMessageBatch(messages: [_message], isFromCache: false),
        );
        await _flushEvents();
        repository.messageEvents.addError(const FormatException('bad message'));
        await _flushEvents();
        expect(cubit.state.messages, hasLength(1));
        expect(cubit.state.errorMessage, isNotNull);
        await cubit.close();
        await repository.close();
      },
    );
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
  repository.messageEvents.add(
    ChatMessageBatch(messages: _desc(25, 6), isFromCache: false),
  );
  await _flushEvents();
  return cubit;
}

class _FakeChatRepository implements ChatRepository {
  final StreamController<ChatMessageBatch> messageEvents =
      StreamController<ChatMessageBatch>.broadcast(sync: true);
  ChatDraft? savedDraft;
  bool failSends = false;
  int watchCalls = 0;
  final List<String> sendKeys = [];
  final List<({int limit, String? cursor})> fetchCalls = [];
  Future<ChatMessagePage> Function(int limit, String? cursor)? pageHandler;

  @override
  Stream<ChatMessageBatch> watchMessages(String bookingId) {
    watchCalls++;
    return messageEvents.stream;
  }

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
