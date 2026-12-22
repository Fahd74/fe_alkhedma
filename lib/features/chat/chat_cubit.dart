import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_exceptions.dart';
import '../../core/network/api_models.dart';
import '../booking/domain/booking_models.dart';
import 'domain/chat_draft.dart';
import 'domain/chat_message.dart';
import 'domain/chat_repository.dart';

class ChatState {
  const ChatState({
    this.bookingStatus = BookingStatus.accepted,
    this.messages = const [],
    this.draftText = '',
    this.isLoading = true,
    this.isSending = false,
    this.isReadOnly = false,
    this.isAvailable = true,
    this.isOffline = false,
    this.hasMoreOlder = false,
    this.isLoadingOlder = false,
    this.errorMessage,
    this.validationMessage,
    this.loadOlderError,
  });

  final List<ChatMessage> messages;
  final BookingStatus bookingStatus;
  final String draftText;
  final bool isLoading;
  final bool isSending;
  final bool isReadOnly;
  final bool isAvailable;
  final bool isOffline;
  final bool hasMoreOlder;
  final bool isLoadingOlder;
  final String? errorMessage;
  final String? validationMessage;
  final String? loadOlderError;

  ChatState copyWith({
    BookingStatus? bookingStatus,
    List<ChatMessage>? messages,
    String? draftText,
    bool? isLoading,
    bool? isSending,
    bool? isReadOnly,
    bool? isAvailable,
    bool? isOffline,
    bool? hasMoreOlder,
    bool? isLoadingOlder,
    String? errorMessage,
    bool clearError = false,
    String? validationMessage,
    bool clearValidation = false,
    String? loadOlderError,
    bool clearLoadOlderError = false,
  }) => ChatState(
    bookingStatus: bookingStatus ?? this.bookingStatus,
    messages: messages ?? this.messages,
    draftText: draftText ?? this.draftText,
    isLoading: isLoading ?? this.isLoading,
    isSending: isSending ?? this.isSending,
    isReadOnly: isReadOnly ?? this.isReadOnly,
    isAvailable: isAvailable ?? this.isAvailable,
    isOffline: isOffline ?? this.isOffline,
    hasMoreOlder: hasMoreOlder ?? this.hasMoreOlder,
    isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    validationMessage: clearValidation
        ? null
        : validationMessage ?? this.validationMessage,
    loadOlderError: clearLoadOlderError
        ? null
        : loadOlderError ?? this.loadOlderError,
  );
}

class ChatCubit extends Cubit<ChatState> {
  ChatCubit({
    required ChatRepository repository,
    required String ownerUid,
    required String bookingId,
    required BookingStatus bookingStatus,
  }) : _repository = repository,
       _ownerUid = ownerUid,
       _bookingId = bookingId,
       _bookingStatus = bookingStatus,
       super(
         ChatState(
           bookingStatus: bookingStatus,
           isReadOnly: bookingStatus.isTerminal,
           isAvailable: _isReadableStatus(bookingStatus),
         ),
       );

  final ChatRepository _repository;
  final String _ownerUid;
  final String _bookingId;
  BookingStatus _bookingStatus;
  StreamSubscription<ChatMessageBatch>? _messageSubscription;
  Future<void> _pendingDraftWrite = Future.value();
  ChatDraft? _draft;
  bool _started = false;

  /// Realtime window size; matches the bounded Firestore listener and the
  /// first REST page used to seed the opaque pagination cursor.
  static const int pageSize = 20;

  /// Every message seen this session, keyed by messageId. The realtime
  /// listener only carries the latest [pageSize]; older pages merge into
  /// this map so they survive later listener batches. Entries are never
  /// removed within a session except on offline/retry/unreadable resets.
  final Map<String, ChatMessage> _messagesById = {};
  String? _olderCursor;
  bool _cursorSeeded = false;
  bool _olderExhausted = false;

  /// Bumped whenever pagination state is reset (offline, retry, becoming
  /// unreadable, close) so a fetch that was in flight is discarded instead
  /// of resurrecting cleared history.
  int _generation = 0;

  // Writable while the accepted Booking is active. SRS FR-CHAT-005 keeps
  // existing history readable after Completed, Cancelled, and Rejected.
  // Firestore Rules and Backend READABLE_STATUSES mirror this set.
  static bool _isReadableStatus(BookingStatus status) => switch (status) {
    BookingStatus.accepted ||
    BookingStatus.onTheWay ||
    BookingStatus.inProgress ||
    BookingStatus.completed ||
    BookingStatus.cancelled ||
    BookingStatus.rejected => true,
    BookingStatus.pending ||
    BookingStatus.clarification => false,
  };

  Future<void> start() async {
    if (_started || isClosed) return;
    if (!_isReadableStatus(_bookingStatus)) {
      emit(
        state.copyWith(
          isLoading: false,
          isAvailable: false,
          isReadOnly: true,
          hasMoreOlder: false,
          isLoadingOlder: false,
          clearLoadOlderError: true,
          errorMessage: 'المحادثة متاحة بعد قبول الحجز فقط.',
        ),
      );
      return;
    }
    _started = true;

    try {
      _draft = await _repository.loadDraft(
        ownerUid: _ownerUid,
        bookingId: _bookingId,
      );
      if (isClosed) return;
      if (!_isReadableStatus(_bookingStatus)) {
        _started = false;
        return;
      }
      emit(
        state.copyWith(
          draftText: _draft?.text ?? '',
          isLoading: true,
          clearError: true,
          clearValidation: true,
        ),
      );
      _listenToMessages();
    } catch (error) {
      _started = false;
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, errorMessage: _safeMessage(error)));
    }
  }

  Future<void> updateBookingStatus(BookingStatus status) async {
    if (isClosed || status == _bookingStatus) return;
    _bookingStatus = status;
    if (!_isReadableStatus(status)) {
      _resetPagination();
      await _messageSubscription?.cancel();
      _messageSubscription = null;
      _started = false;
      if (isClosed) return;
      emit(
        state.copyWith(
          messages: const [],
          bookingStatus: status,
          isLoading: false,
          isReadOnly: true,
          isAvailable: false,
          isOffline: false,
          hasMoreOlder: false,
          isLoadingOlder: false,
          clearLoadOlderError: true,
          errorMessage: 'المحادثة متاحة بعد قبول الحجز فقط.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        bookingStatus: status,
        isReadOnly: status.isTerminal,
        isAvailable: true,
        clearError: true,
      ),
    );
    if (_messageSubscription == null) {
      await start();
    }
  }

  Future<void> retry() async {
    if (isClosed || !_isReadableStatus(_bookingStatus)) return;
    _resetPagination();
    await _messageSubscription?.cancel();
    _messageSubscription = null;
    _started = false;
    if (isClosed) return;
    emit(
      state.copyWith(
        messages: const [],
        isLoading: true,
        isOffline: false,
        hasMoreOlder: false,
        isLoadingOlder: false,
        clearError: true,
        clearLoadOlderError: true,
      ),
    );
    await start();
  }

  /// Loads the next page of messages older than the realtime window.
  ///
  /// The backend cursor is opaque and signed, so the first call seeds it
  /// from the first REST page (same size as the listener window, messages
  /// discarded because the listener already shows them) and then fetches
  /// the page after it. Later calls reuse the stored cursor. A failure
  /// keeps the displayed messages and the cursor, so calling again retries
  /// exactly the failed step; there is no automatic retry.
  Future<void> loadOlderMessages() async {
    if (isClosed ||
        !_isReadableStatus(_bookingStatus) ||
        !state.isAvailable ||
        state.isOffline ||
        state.isLoadingOlder ||
        _olderExhausted ||
        !state.hasMoreOlder) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(isLoadingOlder: true, clearLoadOlderError: true));
    try {
      if (!_cursorSeeded) {
        final seed = await _repository.fetchMessagesPage(
          bookingId: _bookingId,
          limit: pageSize,
        );
        if (!_isCurrent(generation)) return;
        _validatePage(seed);
        _cursorSeeded = true;
        if (!seed.hasMore) {
          _olderExhausted = true;
          _olderCursor = null;
          emit(state.copyWith(isLoadingOlder: false, hasMoreOlder: false));
          return;
        }
        _olderCursor = seed.nextCursor;
      }
      final page = await _repository.fetchMessagesPage(
        bookingId: _bookingId,
        limit: pageSize,
        cursor: _olderCursor,
      );
      if (!_isCurrent(generation)) return;
      _validatePage(page);
      for (final message in page.messages) {
        _messagesById[message.messageId] = message;
      }
      _olderExhausted = !page.hasMore;
      _olderCursor = page.hasMore ? page.nextCursor : null;
      emit(
        state.copyWith(
          messages: _sortedMessages(),
          isLoadingOlder: false,
          hasMoreOlder: page.hasMore,
          clearLoadOlderError: true,
        ),
      );
    } catch (_) {
      if (!_isCurrent(generation)) return;
      emit(
        state.copyWith(
          isLoadingOlder: false,
          loadOlderError: 'تعذر تحميل الرسائل الأقدم.',
        ),
      );
    }
  }

  bool _isCurrent(int generation) => !isClosed && generation == _generation;

  /// A page claiming more history must carry a usable cursor and at least
  /// one message; anything else would loop or stall pagination, so it is
  /// treated as a load failure and the cursor is left untouched.
  void _validatePage(ChatMessagePage page) {
    if (!page.hasMore) return;
    if (page.messages.isEmpty ||
        page.nextCursor == null ||
        page.nextCursor!.isEmpty) {
      throw const FormatException('Chat history page is invalid.');
    }
  }

  void _resetPagination() {
    _generation++;
    _messagesById.clear();
    _olderCursor = null;
    _cursorSeeded = false;
    _olderExhausted = false;
  }

  List<ChatMessage> _sortedMessages() {
    final messages = _messagesById.values.toList()
      ..sort((a, b) {
        final byTime = b.createdAt.compareTo(a.createdAt);
        return byTime != 0 ? byTime : b.messageId.compareTo(a.messageId);
      });
    return List.unmodifiable(messages);
  }

  Future<void> updateDraft(String text) async {
    if (isClosed || state.isReadOnly || state.isSending) return;
    if (text.length > ChatMessage.maxLength) {
      emit(
        state.copyWith(
          validationMessage: 'الرسالة لا يمكن أن تتجاوز 1000 حرف.',
        ),
      );
      return;
    }
    if (text == state.draftText) return;

    if (text.isEmpty) {
      final previousDraft = _draft;
      _draft = null;
      emit(
        state.copyWith(draftText: '', clearError: true, clearValidation: true),
      );
      if (previousDraft != null) {
        await _queueDraftWrite(
          () => _repository.clearDraft(
            ownerUid: _ownerUid,
            bookingId: _bookingId,
            draftId: previousDraft.draftId,
          ),
        );
      }
      return;
    }

    final draft = ChatDraft(
      draftId: _draft?.draftId ?? RequestOptions.generateIdempotencyKey(),
      text: text,
      idempotencyKey: RequestOptions.generateIdempotencyKey(),
    );
    _draft = draft;
    emit(
      state.copyWith(draftText: text, clearError: true, clearValidation: true),
    );
    try {
      await _queueDraftWrite(
        () => _repository.saveDraft(
          ownerUid: _ownerUid,
          bookingId: _bookingId,
          draft: draft,
        ),
      );
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(errorMessage: _safeMessage(error)));
      }
    }
  }

  Future<void> sendDraft() async {
    if (isClosed ||
        state.isReadOnly ||
        !state.isAvailable ||
        state.isSending ||
        state.draftText.isEmpty) {
      return;
    }
    final text = state.draftText;
    if (text.length > ChatMessage.maxLength) {
      emit(
        state.copyWith(
          validationMessage: 'الرسالة لا يمكن أن تتجاوز 1000 حرف.',
        ),
      );
      return;
    }

    final draft =
        _draft ??
        ChatDraft(
          draftId: RequestOptions.generateIdempotencyKey(),
          text: text,
          idempotencyKey: RequestOptions.generateIdempotencyKey(),
        );
    _draft = draft;
    emit(
      state.copyWith(isSending: true, clearError: true, clearValidation: true),
    );

    try {
      await _pendingDraftWrite;
      await _repository.saveDraft(
        ownerUid: _ownerUid,
        bookingId: _bookingId,
        draft: draft,
      );
      await _repository.sendMessage(
        bookingId: _bookingId,
        text: text,
        idempotencyKey: draft.idempotencyKey,
      );
      await _repository.clearDraft(
        ownerUid: _ownerUid,
        bookingId: _bookingId,
        draftId: draft.draftId,
      );
      _draft = null;
      if (!isClosed) {
        emit(state.copyWith(draftText: '', isSending: false, clearError: true));
      }
    } catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(isSending: false, errorMessage: _safeMessage(error)),
        );
      }
    }
  }

  void _listenToMessages() {
    _messageSubscription = _repository
        .watchMessages(_bookingId)
        .listen(
          (batch) {
            if (isClosed) return;
            if (batch.isFromCache) {
              // No approved offline history: drop everything, including
              // any older pages and the cursor, and discard in-flight
              // fetches. Reconnecting re-seeds pagination from scratch.
              _resetPagination();
              emit(
                state.copyWith(
                  messages: const [],
                  isLoading: false,
                  isOffline: true,
                  hasMoreOlder: false,
                  isLoadingOlder: false,
                  clearError: true,
                  clearLoadOlderError: true,
                ),
              );
              return;
            }
            for (final message in batch.messages) {
              _messagesById[message.messageId] = message;
            }
            emit(
              state.copyWith(
                messages: _sortedMessages(),
                isLoading: false,
                isOffline: false,
                // Before pagination starts, a full realtime window is the
                // only signal that older messages may exist; afterwards
                // the API cursor state governs.
                hasMoreOlder: _cursorSeeded || _olderExhausted
                    ? state.hasMoreOlder
                    : batch.messages.length >= pageSize,
                // A window that shrank below a full page before seeding
                // means no older history remains; drop any stale
                // load-older error so its retry cannot dead-end.
                clearLoadOlderError:
                    !_cursorSeeded && batch.messages.length < pageSize,
                clearError: true,
              ),
            );
          },
          onError: (Object error) {
            if (isClosed) return;
            emit(
              state.copyWith(
                isLoading: false,
                errorMessage: _safeMessage(error),
              ),
            );
          },
        );
  }

  Future<void> _queueDraftWrite(Future<void> Function() write) {
    final next = _pendingDraftWrite.then<void>(
      (_) => write(),
      onError: (_, _) => write(),
    );
    _pendingDraftWrite = next;
    return next;
  }

  String _safeMessage(Object error) {
    if (error is ApiException && error.isUnauthorized) {
      return 'انتهت الجلسة. سجّل الدخول مرة أخرى.';
    }
    if (error is ApiException && (error.isForbidden || error.isNotFound)) {
      return 'المحادثة غير متاحة لهذا الحساب.';
    }
    return 'تعذر إتمام العملية.';
  }

  @override
  Future<void> close() async {
    _generation++;
    await _messageSubscription?.cancel();
    return super.close();
  }
}
