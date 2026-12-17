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
  }) => BookingRequestState(
    draft: draft ?? this.draft,
    isSavingDraft: isSavingDraft ?? this.isSavingDraft,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    validationErrors: validationErrors ?? this.validationErrors,
    errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    result: result ?? this.result,
  );
}

class BookingRequestCubit extends Cubit<BookingRequestState> {
  BookingRequestCubit({
    required BookingRequestDraft initialDraft,
    required BookingRequestRepository repository,
    required BookingDraftPersistence draftPersistence,
    required String ownerUid,
    BookingRequestValidator validator = const BookingRequestValidator(),
    DateTime Function()? now,
    String? draftId,
  }) : _repository = repository,
       _draftPersistence = draftPersistence,
       _ownerUid = ownerUid,
       _validator = validator,
       _now = now ?? DateTime.now,
       _draftId = draftId ?? RequestOptions.generateIdempotencyKey(),
       super(BookingRequestState(draft: initialDraft));

  final BookingRequestRepository _repository;
  final BookingDraftPersistence _draftPersistence;
  final String _ownerUid;
  final BookingRequestValidator _validator;
  final DateTime Function() _now;
  final String _draftId;
  String? _idempotencyKey;

  void updateDraft(BookingRequestDraft draft) {
    emit(state.copyWith(draft: draft, validationErrors: const {}, clearError: true));
  }

  Future<void> saveDraft() async {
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
    } catch (error) {
      emit(
        state.copyWith(
          isSavingDraft: false,
          errorMessage: _messageFor(error),
        ),
      );
    }
  }

  Future<bool> submit() async {
    final errors = _validator.validate(state.draft, now: _now);
    if (errors.isNotEmpty) {
      emit(state.copyWith(validationErrors: errors, clearError: true));
      return false;
    }

    _idempotencyKey ??= RequestOptions.generateIdempotencyKey();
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
    return 'تعذر تنفيذ الطلب الآن. حاولي مرة أخرى.';
  }

  Map<String, String> _fieldErrors(Map<String, dynamic> rawErrors) => {
    for (final entry in rawErrors.entries)
      entry.key: entry.value is List
          ? (entry.value as List).join('، ')
          : '${entry.value}',
  };
}
