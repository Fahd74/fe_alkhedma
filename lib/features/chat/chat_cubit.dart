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
    this.errorMessage,
    this.validationMessage,
  });

  final List<ChatMessage> messages;
  final BookingStatus bookingStatus;
  final String draftText;
  final bool isLoading;
  final bool isSending;
  final bool isReadOnly;
  final bool isAvailable;
  final bool isOffline;
  final String? errorMessage;
  final String? validationMessage;

  ChatState copyWith({
    BookingStatus? bookingStatus,
    List<ChatMessage>? messages,
    String? draftText,
    bool? isLoading,
    bool? isSending,
    bool? isReadOnly,
    bool? isAvailable,
    bool? isOffline,
    String? errorMessage,
    bool clearError = false,
    String? validationMessage,
    bool clearValidation = false,
  }) => ChatState(
    bookingStatus: bookingStatus ?? this.bookingStatus,
    messages: messages ?? this.messages,
    draftText: draftText ?? this.draftText,
    isLoading: isLoading ?? this.isLoading,
    isSending: isSending ?? this.isSending,
    isReadOnly: isReadOnly ?? this.isReadOnly,
    isAvailable: isAvailable ?? this.isAvailable,
    isOffline: isOffline ?? this.isOffline,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    validationMessage: clearValidation
        ? null
        : validationMessage ?? this.validationMessage,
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

  // Readable only in post-acceptance states (decision 2026-12-20): writable
  // while scheduled, read-only after Completed/Cancelled. Rejected has no
  // chat at all -- rejection is pre-acceptance and the chat root is created
  // on acceptance -- so it is deliberately not `isTerminal` here. Firestore
  // Rules (chatIsReadable) and Backend READABLE_STATUSES mirror this set.
  static bool _isReadableStatus(BookingStatus status) => switch (status) {
    BookingStatus.accepted ||
    BookingStatus.onTheWay ||
    BookingStatus.inProgress ||
    BookingStatus.completed ||
    BookingStatus.cancelled => true,
    BookingStatus.pending ||
    BookingStatus.clarification ||
    BookingStatus.rejected => false,
  };

  Future<void> start() async {
    if (_started || isClosed) return;
    if (!_isReadableStatus(_bookingStatus)) {
      emit(
        state.copyWith(
          isLoading: false,
          isAvailable: false,
          isReadOnly: true,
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
      await _messageSubscription?.cancel();
      _messageSubscription = null;
      _started = false;
      emit(
        state.copyWith(
          messages: const [],
          bookingStatus: status,
          isLoading: false,
          isReadOnly: true,
          isAvailable: false,
          isOffline: false,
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
    await _messageSubscription?.cancel();
    _messageSubscription = null;
    _started = false;
    emit(state.copyWith(isLoading: true, clearError: true));
    await start();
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
            emit(
              state.copyWith(
                messages: batch.isFromCache ? const [] : batch.messages,
                isLoading: false,
                isOffline: batch.isFromCache,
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
    await _messageSubscription?.cancel();
    return super.close();
  }
}
