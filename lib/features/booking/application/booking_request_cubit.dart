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

  String get draftId => _draftId;

  String _draftSignature(BookingRequestDraft draft) => jsonEncode({
    'providerId': draft.providerId,
    'providerServiceId': draft.providerServiceId,
    'problemDescription': draft.problemDescription.trim(),
    'initialOfferEgp': draft.initialOfferEgp.trim(),
    'initialOfferNote': draft.initialOfferNote.trim(),
    'requestedAppointmentAt': draft.requestedAppointmentAt?.toUtc().toIso8601String(),
    'mediaAssetIds': draft.mediaAssetIds,
    'serviceAddress': draft.serviceAddress?.toJson(),
  });

  void updateDraft(BookingRequestDraft draft) {
    final nextSignature = _draftSignature(draft);
    if (_idempotencyPayloadSignature != null &&
        _idempotencyPayloadSignature != nextSignature) {
      // Any draft edit creates a new request payload, so never reuse a prior
      // idempotency key from a failed attempt.
      _idempotencyKey = null;
      _idempotencyPayloadSignature = null;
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
    try {
      final stored = await _draftPersistence.loadLatest(
        ownerUid: _ownerUid,
        providerId: state.draft.providerId,
      );
      if (stored == null) return null;
      _draftId = stored.draftId;
      emit(
        state.copyWith(
          draft: stored.draft,
          validationErrors: const {},
          clearError: true,
          clearResult: true,
        ),
      );
      return stored;
    } catch (error) {
      emit(state.copyWith(errorMessage: _messageFor(error)));
      return null;
    }
  }

  Future<bool> saveDraft() async {
    emit(state.copyWith(isSavingDraft: true, clearError: true));
    try {
      final timestamp = _now();
      await _draftPersistence.save(
        ownerUid: _ownerUid,
        draftId: _draftId,
        draft: state.draft,
        createdAt: timestamp,
        updatedAt: timestamp,
      );
      emit(state.copyWith(isSavingDraft: false));
      return true;
    } catch (error) {
      emit(
        state.copyWith(isSavingDraft: false, errorMessage: _messageFor(error)),
      );
      return false;
    }
  }

  Future<bool> submit() async {
    final errors = _validator.validate(state.draft, now: _now);
    if (errors.isNotEmpty) {
      emit(state.copyWith(validationErrors: errors, clearError: true));
      return false;
    }

    final payloadSignature = _draftSignature(state.draft);
    if (_idempotencyPayloadSignature != payloadSignature) {
      _idempotencyKey = RequestOptions.generateIdempotencyKey();
      _idempotencyPayloadSignature = payloadSignature;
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
      emit(state.copyWith(isSubmitting: false, result: result));
      return true;
    } catch (error) {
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
