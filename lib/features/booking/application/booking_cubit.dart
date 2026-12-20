import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../data/booking_draft_conflict_handler.dart';
import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';
import 'booking_state.dart';

class BookingCubit extends Cubit<BookingState> {
  BookingCubit(this._repository, {Booking? initialBooking})
    : super(
        BookingState(
          selectedScheduleDate: DateTime.now(),
          selectedBooking: initialBooking,
        ),
      );

  final BookingRepository _repository;
  final Map<String, Future<void>> _bookingRefreshes = {};

  void dismissConflictReview() {
    emit(
      state.copyWith(
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
        clearError: true,
      ),
    );
  }

  Future<void> loadProviderRequests({String? cursor}) async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearValidation: true,
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
      ),
    );
    try {
      final all = await _repository.getProviderBookingRequests(cursor: cursor);
      final filtered =
          all.where((b) => b.status.isProviderRequestInbox).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(state.copyWith(isLoading: false, requests: filtered));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> loadScheduleMonth(DateTime monthAnchor, {String? cursor}) async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearValidation: true,
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
      ),
    );
    try {
      final all = await _repository.getProviderScheduleForMonth(
        year: monthAnchor.year,
        month: monthAnchor.month,
        cursor: cursor,
      );
      final filtered =
          all
              .where(
                (b) =>
                    (b.status == BookingStatus.accepted ||
                    b.status == BookingStatus.onTheWay ||
                    b.status == BookingStatus.inProgress),
              )
              .toList()
            ..sort((a, b) {
              final aDate = a.confirmedAppointment ?? a.requestedAppointment;
              final bDate = b.confirmedAppointment ?? b.requestedAppointment;
              return aDate.compareTo(bDate);
            });
      emit(state.copyWith(isLoading: false, scheduleBookings: filtered));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  void selectScheduleDay(DateTime day) {
    emit(
      state.copyWith(
        selectedScheduleDate: DateTime(day.year, day.month, day.day),
        clearValidation: true,
      ),
    );
  }

  Future<void> loadHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearValidation: true,
        historyStatusFilter: statusFilter,
        clearHistoryFilter: statusFilter == null,
        conflictKind: BookingConflictKind.none,
      ),
    );
    try {
      final all = await _repository.getBookingHistory(
        statusFilter: statusFilter,
        cursor: cursor,
      );
      final filtered =
          all
              .where(
                (b) =>
                    b.status.isTerminal &&
                    (statusFilter == null || b.status == statusFilter),
              )
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(state.copyWith(isLoading: false, historyBookings: filtered));
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> openBookingDetails(Booking initial) {
    emit(
      state.copyWith(
        selectedBooking: initial,
        clearError: true,
        clearValidation: true,
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
      ),
    );
    return Future<void>.value();
  }

  Future<void> refreshBookingDetails(String bookingId) {
    final existing = _bookingRefreshes[bookingId];
    if (existing != null) return existing;
    final refresh = _refreshBookingDetails(bookingId);
    _bookingRefreshes[bookingId] = refresh;
    return refresh.whenComplete(() {
      if (identical(_bookingRefreshes[bookingId], refresh)) {
        _bookingRefreshes.remove(bookingId);
      }
    });
  }

  Future<void> _refreshBookingDetails(String bookingId) async {
    try {
      final fresh = await _repository.getBookingDetails(bookingId);
      if (!isClosed && state.selectedBooking?.id == bookingId) {
        emit(state.copyWith(selectedBooking: fresh));
      }
    } catch (_) {
      // Keep the last rendered snapshot when a read refresh fails.
    }
  }

  Future<void> acceptOffer({
    required Booking booking,
    required String offerId,
  }) async {
    final offer = booking.offers.where((item) => item.id == offerId);
    if (booking.status != BookingStatus.pending ||
        booking.isPriceAgreed ||
        offer.isEmpty ||
        offer.first.status.toUpperCase() != 'PENDING') {
      emit(
        state.copyWith(
          validationMessage: 'لا يمكن قبول هذا العرض في حالة الحجز الحالية.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.acceptPriceOffer(
        bookingId: booking.id,
        offerId: offerId,
        expectedVersion: booking.version,
        idempotencyKey: key,
      ),
    );
  }

  Future<void> submitCounterOffer({
    required Booking booking,
    required int amountPiastres,
    String? note,
  }) async {
    if (booking.status != BookingStatus.pending || booking.isPriceAgreed) {
      emit(
        state.copyWith(
          validationMessage: 'لا يمكن تقديم عرض مضاد في حالة الحجز الحالية.',
        ),
      );
      return;
    }
    if (amountPiastres <= 0) {
      emit(
        state.copyWith(
          validationMessage: 'يجب إدخال قيمة عرض صحيحة أكبر من صفر بالقروش.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.submitCounterOffer(
        bookingId: booking.id,
        amountPiastres: amountPiastres,
        expectedVersion: booking.version,
        idempotencyKey: key,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );
  }

  Future<void> proposeAppointment({
    required Booking booking,
    required DateTime proposedAt,
    String? note,
  }) async {
    if (booking.status != BookingStatus.pending &&
        booking.status != BookingStatus.accepted) {
      emit(
        state.copyWith(
          validationMessage: 'لا يمكن اقتراح موعد في حالة الحجز الحالية.',
        ),
      );
      return;
    }
    if (!proposedAt.isAfter(DateTime.now())) {
      emit(
        state.copyWith(
          validationMessage: 'يجب أن يكون الموعد المقترح في وقت لاحق للآن.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.proposeAppointment(
        bookingId: booking.id,
        proposedAt: proposedAt,
        expectedVersion: booking.version,
        idempotencyKey: key,
        note: note?.trim().isEmpty == true ? null : note?.trim(),
      ),
    );
  }

  Future<void> respondToAppointmentProposal({
    required Booking booking,
    required String proposalId,
    required bool accept,
  }) async {
    final proposal = booking.appointmentProposals.where(
      (item) => item.id == proposalId,
    );
    if ((booking.status != BookingStatus.pending &&
            booking.status != BookingStatus.accepted) ||
        proposal.isEmpty ||
        proposal.first.status.toLowerCase() != 'pending') {
      emit(
        state.copyWith(
          validationMessage:
              'لا يمكن الرد على هذا الموعد في حالة الحجز الحالية.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.respondToAppointmentProposal(
        bookingId: booking.id,
        proposalId: proposalId,
        accept: accept,
        expectedVersion: booking.version,
        idempotencyKey: key,
      ),
    );
  }

  Future<bool> requestClarification({
    required Booking booking,
    String? text,
    List<String> mediaAssetIds = const [],
  }) async {
    if (booking.status != BookingStatus.pending ||
        booking.clarifications.any((item) => item.isOpen)) {
      emit(
        state.copyWith(
          validationMessage: 'لا يمكن طلب استفسار في حالة الحجز الحالية.',
        ),
      );
      return false;
    }
    final cleanText = text?.trim() ?? '';
    if (cleanText.isEmpty && mediaAssetIds.isEmpty) {
      emit(
        state.copyWith(
          validationMessage: 'أدخل نص الاستفسار أو أرفق صورة قبل الإرسال.',
        ),
      );
      return false;
    }
    return _runMutation(
      booking: booking,
      action: (key) => _repository.requestClarification(
        bookingId: booking.id,
        expectedVersion: booking.version,
        idempotencyKey: key,
        text: cleanText.isEmpty ? null : cleanText,
        mediaAssetIds: mediaAssetIds,
      ),
    );
  }

  Future<bool> respondToClarification({
    required Booking booking,
    required String clarificationId,
    String? text,
    List<String> mediaIds = const [],
  }) async {
    if (booking.status != BookingStatus.clarification ||
        !booking.clarifications.any(
          (item) => item.id == clarificationId && item.isOpen,
        )) {
      emit(
        state.copyWith(
          validationMessage:
              'لا يمكن الرد على الاستفسار في حالة الحجز الحالية.',
        ),
      );
      return false;
    }
    final cleanText = text?.trim() ?? '';
    if (cleanText.isEmpty && mediaIds.isEmpty) {
      emit(
        state.copyWith(
          validationMessage: 'أدخل الرد أو أرفق صورة قبل الإرسال.',
        ),
      );
      return false;
    }
    if (mediaIds.length > 1) {
      emit(
        state.copyWith(validationMessage: 'يمكن إرفاق صورة واحدة فقط في الرد.'),
      );
      return false;
    }
    return _runMutation(
      booking: booking,
      action: (key) => _repository.respondToClarification(
        bookingId: booking.id,
        clarificationId: clarificationId,
        expectedVersion: booking.version,
        idempotencyKey: key,
        text: cleanText.isEmpty ? null : cleanText,
        mediaIds: mediaIds,
      ),
    );
  }

  Future<void> rejectBooking({
    required Booking booking,
    required BookingRejectionReason reason,
    String? details,
  }) async {
    if (!booking.status.isProviderRequestInbox) {
      emit(
        state.copyWith(
          validationMessage: 'لا يمكن رفض الطلب في حالة الحجز الحالية.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.rejectBooking(
        bookingId: booking.id,
        reason: reason,
        expectedVersion: booking.version,
        idempotencyKey: key,
        details: details?.trim().isEmpty == true ? null : details?.trim(),
      ),
    );
  }

  Future<void> cancelBooking({
    required Booking booking,
    required BookingCancellationReason reason,
    String? details,
    bool isCustomer = false,
  }) async {
    final canCancel = isCustomer
        ? booking.status.allowsCancellationBeforeTravel
        : booking.status == BookingStatus.accepted;
    if (!canCancel) {
      emit(
        state.copyWith(
          validationMessage: 'يمكن إلغاء الحجز قبل بدء التنقل فقط.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      action: (key) => _repository.cancelBooking(
        bookingId: booking.id,
        reason: reason,
        expectedVersion: booking.version,
        idempotencyKey: key,
        details: details?.trim().isEmpty == true ? null : details?.trim(),
      ),
    );
  }

  Future<void> transitionStatus({
    required Booking booking,
    required BookingStatus targetStatus,
  }) async {
    final allowed = switch (booking.status) {
      BookingStatus.accepted =>
        targetStatus == BookingStatus.onTheWay ||
            targetStatus == BookingStatus.inProgress,
      BookingStatus.onTheWay => targetStatus == BookingStatus.inProgress,
      BookingStatus.inProgress => targetStatus == BookingStatus.completed,
      _ => false,
    };

    if (!allowed) {
      emit(
        state.copyWith(
          validationMessage: 'هذا الانتقال غير مسموح به من الحالة الحالية.',
        ),
      );
      return;
    }

    await _runMutation(
      booking: booking,
      action: (key) => _repository.transitionExecutionStatus(
        bookingId: booking.id,
        targetStatus: targetStatus,
        expectedVersion: booking.version,
        idempotencyKey: key,
      ),
    );
  }

  Future<bool> _runMutation({
    required Booking booking,
    required Future<Booking> Function(String idempotencyKey) action,
  }) async {
    final key = RequestOptions.generateIdempotencyKey();
    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearValidation: true,
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
      ),
    );
    try {
      final updated = await action(key);
      emit(
        state.copyWith(
          isSubmitting: false,
          selectedBooking: updated,
          requests: _replaceInList(state.requests, updated),
          scheduleBookings: _replaceInList(state.scheduleBookings, updated),
          historyBookings: _replaceInList(state.historyBookings, updated),
        ),
      );
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        final isStateConflict = e.code?.toUpperCase() == 'STATE_CONFLICT';
        Booking? refreshed;
        try {
          refreshed = await _repository.getBookingDetails(booking.id);
        } catch (_) {}
        final latest = refreshed ?? booking;
        final comparison = const BookingDraftConflictHandler().compareVersions(
          baseBookingVersion: booking.version,
          serverBookingVersion: latest.version,
          serverBookingStatus: latest.status.wireValue,
          changedFields: [
            if (booking.version != latest.version) 'version',
            if (booking.status != latest.status) 'status',
          ],
        );
        emit(
          state.copyWith(
            isSubmitting: false,
            selectedBooking: latest,
            conflictKind: isStateConflict
                ? BookingConflictKind.stateConflict
                : BookingConflictKind.versionConflict,
            conflictSnapshot: BookingConflictSnapshot(
              baseVersion: comparison.baseVersion,
              baseStatus: booking.status,
              latestVersion: comparison.serverVersion,
              latestStatus: latest.status,
            ),
            errorMessage: isStateConflict
                ? 'تغيرت حالة الحجز ولا يمكن إتمام هذا الإجراء. راجع الحالة الحالية.'
                : 'تم تحديث الحجز من طرف آخر. راجع أحدث نسخة قبل إعادة المحاولة.',
          ),
        );
        return false;
      }
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
      return false;
    } catch (e) {
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
      return false;
    }
  }

  List<Booking> _replaceInList(List<Booking> items, Booking updated) {
    return items.map((item) => item.id == updated.id ? updated : item).toList();
  }

  String _friendlyErrorMessage(Object error) {
    if (error is ApiException) {
      return error.message.isNotEmpty
          ? error.message
          : 'تعذر إتمام الطلب، حاول مرة أخرى.';
    }
    return 'حدث خطأ غير متوقع، حاول مرة أخرى.';
  }
}
