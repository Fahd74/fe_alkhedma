import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../data/booking_draft_repository.dart';
import '../data/booking_request_repository.dart';
import '../domain/booking_request.dart';
import '../domain/booking_request_validator.dart';

class BookingRequestState {
  const BookingRequestState({
    required this.draft,
    this.isSavingDraft = false,
    this.isSubmitting = false,
    this.validationErrors = const {},
    this.errorMessage,
    this.result,
  });

  final BookingRequestDraft draft;
  final bool isSavingDraft;
  final bool isSubmitting;
  final Map<String, String> validationErrors;
  final String? errorMessage;
  final BookingCreationResult? result;

  bool get isBusy => isSavingDraft || isSubmitting;

  BookingRequestState copyWith({
    BookingRequestDraft? draft,
    bool? isSavingDraft,
    bool? isSubmitting,
    Map<String, String>? validationErrors,
    String? errorMessage,
    bool clearError = false,
    BookingCreationResult? result,
    bool clearResult = false,
  }) => BookingRequestState(
    draft: draft ?? this.draft,
    isSavingDraft: isSavingDraft ?? this.isSavingDraft,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    validationErrors: validationErrors ?? this.validationErrors,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    result: clearResult ? null : result ?? this.result,
  );
}

class BookingRequestCubit extends Cubit<BookingRequestState> {
  BookingRequestCubit({
    required BookingRequestDraft initialDraft,
    required this._repository,
    required this._draftPersistence,
    required this._ownerUid,
    this._validator = const BookingRequestValidator(),
    DateTime Function()? now,
    String? draftId,
  }) : _now = now ?? DateTime.now,
       _draftId = draftId ?? RequestOptions.generateIdempotencyKey(),
       super(BookingRequestState(draft: initialDraft));

  final BookingRequestRepository _repository;
  final BookingDraftPersistence _draftPersistence;
  final String _ownerUid;
  final BookingRequestValidator _validator;
  final DateTime Function() _now;
  String _draftId;
  String? _idempotencyKey;
  String? _idempotencyPayloadSignature;
  DateTime? _firstAttemptAt;
  bool _retryStateKnown = true;
  bool _draftLoadFailed = false;

  static const _reconcileMessage =
      'تعذر التحقق من نتيجة الإرسال. راجع سجل الحجوزات قبل إرسال طلب جديد.';

  bool get _needsReconciliation {
    if (!_retryStateKnown || _draftLoadFailed) return true;
    final attempted = _firstAttemptAt;
    if (attempted == null) return false;
    final age = _now().toUtc().difference(attempted);
    return age.isNegative || age >= const Duration(hours: 24);
  }

  Future<void> _persistDraft(DateTime timestamp) => _draftPersistence.save(
    ownerUid: _ownerUid,
    draftId: _draftId,
    draft: state.draft,
    createdAt: timestamp,
    updatedAt: timestamp,
    idempotencyKey: _idempotencyKey,
    firstAttemptAt: _firstAttemptAt,
  );

  String get draftId => _draftId;

  String _draftSignature(BookingRequestDraft draft) =>
      jsonEncode(draft.toBookingCommandJson());

  void updateDraft(BookingRequestDraft draft) {
    if (isClosed || state.isBusy) return;
    if (_needsReconciliation) {
      emit(state.copyWith(errorMessage: _reconcileMessage));
      return;
    }
    final nextSignature = _draftSignature(draft);
    if (_idempotencyPayloadSignature != null &&
        _idempotencyPayloadSignature != nextSignature) {
      // Any draft edit creates a new request payload, so never reuse a prior
      // idempotency key from a failed attempt.
      _idempotencyKey = null;
      _idempotencyPayloadSignature = null;
      _firstAttemptAt = null;
    }
    emit(
      state.copyWith(
        draft: draft,
        validationErrors: const {},
        clearError: true,
        clearResult: true,
      ),
    );
  }

  Future<StoredBookingDraft?> restoreDraft() async {
    if (isClosed || state.isBusy) return null;
    emit(state.copyWith(isSavingDraft: true));
    try {
      final stored = await _draftPersistence.loadLatest(
        ownerUid: _ownerUid,
        providerId: state.draft.providerId,
      );
      if (isClosed) return null;
      _draftLoadFailed = false;
      if (stored == null) {
        emit(state.copyWith(isSavingDraft: false));
        return null;
      }
      _draftId = stored.draftId;
      _idempotencyKey = stored.idempotencyKey;
      _firstAttemptAt = stored.firstAttemptAt;
      _retryStateKnown = stored.retryStateKnown;
      _idempotencyPayloadSignature = _idempotencyKey == null
          ? null
          : _draftSignature(stored.draft);
      emit(
        state.copyWith(
          draft: stored.draft,
          isSavingDraft: false,
          errorMessage: _needsReconciliation ? _reconcileMessage : null,
          validationErrors: const {},
          clearError: !_needsReconciliation,
          clearResult: true,
        ),
      );
      return stored;
    } catch (error) {
      _draftLoadFailed = true;
      if (!isClosed) {
        emit(
          state.copyWith(
            isSavingDraft: false,
            errorMessage: _messageFor(error),
          ),
        );
      }
      return null;
    }
  }

  Future<bool> saveDraft() async {
    if (isClosed || state.isBusy) return false;
    if (_needsReconciliation) {
      emit(state.copyWith(errorMessage: _reconcileMessage));
      return false;
    }
    emit(state.copyWith(isSavingDraft: true, clearError: true));
    try {
      final timestamp = _now();
      await _persistDraft(timestamp);
      if (isClosed) return false;
      emit(state.copyWith(isSavingDraft: false));
      return true;
    } catch (error) {
      if (isClosed) return false;
      emit(
        state.copyWith(isSavingDraft: false, errorMessage: _messageFor(error)),
      );
      return false;
    }
  }

  Future<bool> submit() async {
    if (isClosed || state.isBusy) return false;
    if (_needsReconciliation) {
      emit(state.copyWith(errorMessage: _reconcileMessage));
      return false;
    }
    final errors = _validator.validate(state.draft, now: _now);
    if (errors.isNotEmpty) {
      emit(state.copyWith(validationErrors: errors, clearError: true));
      return false;
    }

    final payloadSignature = _draftSignature(state.draft);
    if (_idempotencyPayloadSignature != payloadSignature) {
      _idempotencyKey = RequestOptions.generateIdempotencyKey();
      _idempotencyPayloadSignature = payloadSignature;
      _firstAttemptAt = null;
    } else {
      _idempotencyKey ??= RequestOptions.generateIdempotencyKey();
    }
    emit(
      state.copyWith(
        isSubmitting: true,
        validationErrors: const {},
        clearError: true,
      ),
    );
    try {
      _firstAttemptAt ??= _now().toUtc();
      await _persistDraft(_now().toUtc());
      if (isClosed) return false;
      if (_needsReconciliation) {
        emit(
          state.copyWith(isSubmitting: false, errorMessage: _reconcileMessage),
        );
        return false;
      }
      final result = await _repository.create(
        draft: state.draft,
        idempotencyKey: _idempotencyKey!,
      );
      try {
        await _draftPersistence.delete(ownerUid: _ownerUid, draftId: _draftId);
      } catch (_) {
        // The confirmed booking must not be reported as failed because local
        // cleanup could not complete. The draft store remains encrypted.
      }
      // A successful command is a new submission boundary. Explicit retries
      // after an error keep the old key, but the next new submit gets a key.
      _idempotencyKey = null;
      _idempotencyPayloadSignature = null;
      _firstAttemptAt = null;
      if (isClosed) return true;
      emit(state.copyWith(isSubmitting: false, result: result));
      return true;
    } catch (error) {
      if (isClosed) return false;
      final fieldErrors = error is ApiException && error.fieldErrors != null
          ? _fieldErrors(error.fieldErrors!)
          : const <String, String>{};
      emit(
        state.copyWith(
          isSubmitting: false,
          validationErrors: fieldErrors,
          errorMessage: _messageFor(error),
        ),
      );
      return false;
    }
  }

  String _messageFor(Object error) {
    if (error is ApiException) return error.message;
    if (error is FormatException) return error.message;
    return 'تعذر تنفيذ الطلب الآن. حاول مرة أخرى.';
  }

  Map<String, String> _fieldErrors(Map<String, dynamic> rawErrors) => {
    for (final entry in rawErrors.entries)
      entry.key: entry.value is List
          ? (entry.value as List).join('، ')
          : '${entry.value}',
  };
}
