import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../data/bookings_repository.dart';
import '../domain/booking_models.dart';

class ProviderBookingState {
  final bool isLoading;
  final bool isSubmitting;
  final BookingUserRole currentRole;
  final ServerSyncState serverSyncState;
  final List<BookingItem> activeBookings;
  final List<BookingItem> historyBookings;
  final BookingItem? selectedBooking;
  final String? feedbackMessage;
  final String? errorMessage;

  const ProviderBookingState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.currentRole = BookingUserRole.provider,
    this.serverSyncState = ServerSyncState.synced,
    this.activeBookings = const [],
    this.historyBookings = const [],
    this.selectedBooking,
    this.feedbackMessage,
    this.errorMessage,
  });

  bool get hasConflict => serverSyncState == ServerSyncState.conflict409;

  ProviderBookingState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    BookingUserRole? currentRole,
    ServerSyncState? serverSyncState,
    List<BookingItem>? activeBookings,
    List<BookingItem>? historyBookings,
    BookingItem? selectedBooking,
    bool clearSelectedBooking = false,
    String? feedbackMessage,
    bool clearFeedback = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProviderBookingState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      currentRole: currentRole ?? this.currentRole,
      serverSyncState: serverSyncState ?? this.serverSyncState,
      activeBookings: activeBookings ?? this.activeBookings,
      historyBookings: historyBookings ?? this.historyBookings,
      selectedBooking: clearSelectedBooking
          ? null
          : (selectedBooking ?? this.selectedBooking),
      feedbackMessage: clearFeedback
          ? null
          : (feedbackMessage ?? this.feedbackMessage),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProviderBookingCubit extends Cubit<ProviderBookingState> {
  final BookingsRepository _repository;

  ProviderBookingCubit(
    this._repository, {
    BookingUserRole initialRole = BookingUserRole.provider,
    List<BookingItem> initialActive = const [],
    List<BookingItem> initialHistory = const [],
    BookingItem? initialSelected,
  }) : super(
         ProviderBookingState(
           currentRole: initialRole,
           activeBookings: initialActive,
           historyBookings: initialHistory,
           selectedBooking: initialSelected ??
               (initialActive.isNotEmpty ? initialActive.first : null),
         ),
       );

  void setRole(BookingUserRole role) {
    emit(
      state.copyWith(
        currentRole: role,
        clearError: true,
        clearFeedback: true,
      ),
    );
  }

  void selectBooking(BookingItem booking) {
    emit(
      state.copyWith(
        selectedBooking: booking,
        serverSyncState: ServerSyncState.synced,
        clearError: true,
        clearFeedback: true,
      ),
    );
  }

  Future<void> submitBookingRequest(CreateBookingDraft draft) async {
    final validationError = draft.validate();
    if (validationError != null) {
      emit(
        state.copyWith(
          errorMessage: validationError,
          clearFeedback: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final created = await _repository.createBooking(draft);
      final nextActive = [created, ...state.activeBookings];
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState: ServerSyncState.synced,
          activeBookings: nextActive,
          selectedBooking: created,
          feedbackMessage: 'تم إرسال طلب الحجز بنجاح.',
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState:
              e.isConflict ? ServerSyncState.conflict409 : ServerSyncState.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState: ServerSyncState.error,
          errorMessage: 'تعذر إرسال طلب الحجز حالياً.',
        ),
      );
    }
  }

  Future<void> loadBookings({String? historyStatus}) async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final active = await _repository.fetchActiveBookings();
      final history = await _repository.fetchHistoryBookings(
        status: historyStatus,
      );
      final currentId = state.selectedBooking?.id;
      BookingItem? nextSelected;
      if (currentId != null) {
        for (final item in [...active, ...history]) {
          if (item.id == currentId) {
            nextSelected = item;
            break;
          }
        }
      }
      nextSelected ??= active.isNotEmpty ? active.first : null;

      emit(
        state.copyWith(
          isLoading: false,
          serverSyncState: ServerSyncState.synced,
          activeBookings: active,
          historyBookings: history,
          selectedBooking: nextSelected,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          serverSyncState:
              e.isConflict ? ServerSyncState.conflict409 : ServerSyncState.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          serverSyncState: ServerSyncState.error,
          errorMessage: 'تعذر تحميل قائمة الحجوزات حالياً.',
        ),
      );
    }
  }

  Future<void> syncLatestFromServer([String? bookingId]) async {
    final targetId = bookingId ?? state.selectedBooking?.id;
    if (targetId == null || targetId.isEmpty) {
      await loadBookings();
      return;
    }
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final updated = await _repository.fetchBookingDetails(targetId);
      _upsertBooking(
        updated,
        feedbackMessage: 'تمت مزامنة حالة الحجز مع أحدث بيانات الخادم.',
        syncState: ServerSyncState.synced,
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState:
              e.isConflict ? ServerSyncState.conflict409 : ServerSyncState.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState: ServerSyncState.error,
          errorMessage: 'تعذر مزامنة بيانات الحجز من الخادم.',
        ),
      );
    }
  }

  Future<void> sendCounterOffer({
    required String bookingId,
    required int amountPiastres,
    String? note,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: 'تم إرسال العرض المضاد بنجاح.',
      action: (version) => _repository.sendCounterOffer(
        bookingId: bookingId,
        amountPiastres: amountPiastres,
        note: note,
        expectedVersion: version,
      ),
    );
  }

  Future<void> decideOffer({
    required String bookingId,
    required String offerId,
    required bool accept,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: accept ? 'تم قبول العرض.' : 'تم رفض العرض.',
      action: (version) => _repository.decideOffer(
        bookingId: bookingId,
        offerId: offerId,
        accept: accept,
        expectedVersion: version,
      ),
    );
  }

  Future<void> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    String? note,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: 'تم إرسال اقتراح الموعد.',
      action: (version) => _repository.proposeAppointment(
        bookingId: bookingId,
        proposedAt: proposedAt,
        note: note,
        expectedVersion: version,
      ),
    );
  }

  Future<void> decideAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: accept ? 'تم تأكيد الموعد.' : 'تم رفض الموعد المقترح.',
      action: (version) => _repository.decideAppointmentProposal(
        bookingId: bookingId,
        proposalId: proposalId,
        accept: accept,
        expectedVersion: version,
      ),
    );
  }

  Future<void> sendClarification({
    required String bookingId,
    required String message,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: 'تم إرسال الاستفسار للعميل.',
      action: (version) => _repository.sendClarification(
        bookingId: bookingId,
        message: message,
        expectedVersion: version,
      ),
    );
  }

  Future<void> updateLifecycleStatus({
    required String bookingId,
    required BookingLifecycleStatus nextStatus,
  }) async {
    await _runMutation(
      bookingId: bookingId,
      successMessage: 'تم تحديث حالة الحجز إلى: ${nextStatus.arabicLabel}.',
      action: (version) => _repository.updateLifecycleStatus(
        bookingId: bookingId,
        nextStatus: nextStatus,
        expectedVersion: version,
      ),
    );
  }

  Future<void> _runMutation({
    required String bookingId,
    required String successMessage,
    required Future<BookingItem> Function(int? expectedVersion) action,
  }) async {
    final currentVersion = _findBooking(bookingId)?.version;
    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final updated = await action(currentVersion);
      _upsertBooking(
        updated,
        feedbackMessage: successMessage,
        syncState: ServerSyncState.synced,
      );
    } on ApiException catch (e) {
      if (e.isConflict) {
        BookingItem? refreshed;
        try {
          refreshed = await _repository.fetchBookingDetails(bookingId);
        } catch (_) {}
        emit(
          state.copyWith(
            isSubmitting: false,
            serverSyncState: ServerSyncState.conflict409,
            selectedBooking: refreshed ?? state.selectedBooking,
            activeBookings: refreshed != null
                ? _replaceInList(state.activeBookings, refreshed)
                : state.activeBookings,
            errorMessage:
                'حدث تعارض (409 Conflict) لأن حالة الحجز تغيرت على الخادم. تم تحديث البيانات لعرض أحدث نسخة.',
          ),
        );
        return;
      }
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState: ServerSyncState.error,
          errorMessage: e.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isSubmitting: false,
          serverSyncState: ServerSyncState.error,
          errorMessage: 'تعذر تنفيذ العملية حالياً.',
        ),
      );
    }
  }

  BookingItem? _findBooking(String bookingId) {
    if (state.selectedBooking?.id == bookingId) {
      return state.selectedBooking;
    }
    for (final item in state.activeBookings) {
      if (item.id == bookingId) return item;
    }
    for (final item in state.historyBookings) {
      if (item.id == bookingId) return item;
    }
    return null;
  }

  void _upsertBooking(
    BookingItem updated, {
    required String feedbackMessage,
    required ServerSyncState syncState,
  }) {
    final nextActive = _replaceInList(state.activeBookings, updated);
    final nextHistory = _replaceInList(state.historyBookings, updated);
    final nextSelected = state.selectedBooking?.id == updated.id
        ? updated
        : state.selectedBooking;

    emit(
      state.copyWith(
        isSubmitting: false,
        serverSyncState: syncState,
        activeBookings: nextActive,
        historyBookings: nextHistory,
        selectedBooking: nextSelected,
        feedbackMessage: feedbackMessage,
        clearError: true,
      ),
    );
  }

  List<BookingItem> _replaceInList(
    List<BookingItem> source,
    BookingItem updated,
  ) {
    final index = source.indexWhere((element) => element.id == updated.id);
    if (index == -1) return source;
    final copy = List<BookingItem>.from(source);
    copy[index] = updated;
    return copy;
  }
}
