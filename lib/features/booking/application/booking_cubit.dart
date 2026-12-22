import 'dart:convert';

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
  int _scheduleLoadGeneration = 0;
  final Set<String> _scheduleVisitedCursors = {};
  DateTime? _scheduleMonthAnchor;
  int _historyLoadGeneration = 0;
  final Set<String> _historyVisitedCursors = {};
  // One retained key per unchanged mutation signature. A key is dropped
  // only when its own operation succeeds, so an unknown-result failure
  // keeps its key even if a different operation runs before the retry.
  final Map<String, String> _pendingMutationKeys = {};

  void dismissConflictReview() {
    emit(
      state.copyWith(
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
        clearError: true,
      ),
    );
  }

  Future<void> loadProviderRequests() async {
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
      final page = await _repository.getProviderBookingRequests();
      final filtered =
          page.items.where((b) => b.status.isProviderRequestInbox).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(
        state.copyWith(
          isLoading: false,
          requests: filtered,
          requestsNextCursor: page.nextCursor,
          clearRequestsNextCursor: page.nextCursor == null,
          requestsHasMore: page.hasMore,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> loadMoreProviderRequests() async {
    if (!state.requestsHasMore ||
        state.isLoadingMoreRequests ||
        state.requestsNextCursor == null) {
      return;
    }
    emit(state.copyWith(isLoadingMoreRequests: true, clearError: true));
    try {
      final page = await _repository.getProviderBookingRequests(
        cursor: state.requestsNextCursor,
      );
      final merged = _mergePage(
        state.requests,
        page.items.where((b) => b.status.isProviderRequestInbox),
      )..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(
        state.copyWith(
          isLoadingMoreRequests: false,
          requests: merged,
          requestsNextCursor: page.nextCursor,
          clearRequestsNextCursor: page.nextCursor == null,
          requestsHasMore: page.hasMore,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingMoreRequests: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> loadActiveBookings() async {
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
      final page = await _repository.getActiveBookings();
      final active =
          page.items.where((booking) => booking.status.isActive).toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(
        state.copyWith(
          isLoading: false,
          activeBookings: active,
          activeNextCursor: page.nextCursor,
          clearActiveNextCursor: page.nextCursor == null,
          activeHasMore: page.hasMore,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(error),
        ),
      );
    }
  }

  Future<void> loadMoreActiveBookings() async {
    if (!state.activeHasMore ||
        state.isLoadingMoreActive ||
        state.activeNextCursor == null) {
      return;
    }
    emit(state.copyWith(isLoadingMoreActive: true, clearError: true));
    try {
      final page = await _repository.getActiveBookings(
        cursor: state.activeNextCursor,
      );
      final merged = _mergePage(
        state.activeBookings,
        page.items.where((booking) => booking.status.isActive),
      )..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      emit(
        state.copyWith(
          isLoadingMoreActive: false,
          activeBookings: merged,
          activeNextCursor: page.nextCursor,
          clearActiveNextCursor: page.nextCursor == null,
          activeHasMore: page.hasMore,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isLoadingMoreActive: false,
          errorMessage: _friendlyErrorMessage(error),
        ),
      );
    }
  }

  List<Booking> _mergePage(List<Booking> existing, Iterable<Booking> page) {
    final byId = {for (final booking in existing) booking.id: booking};
    for (final booking in page) {
      byId[booking.id] = booking;
    }
    return byId.values.toList();
  }

  Future<void> loadScheduleMonth(DateTime monthAnchor) async {
    final loadGeneration = ++_scheduleLoadGeneration;
    final requestedMonth = DateTime(monthAnchor.year, monthAnchor.month);
    _scheduleMonthAnchor = requestedMonth;
    _scheduleVisitedCursors.clear();
    emit(
      state.copyWith(
        isLoading: true,
        scheduleBookings: const [],
        scheduleHasMore: false,
        isLoadingMoreSchedule: false,
        clearScheduleNextCursor: true,
        clearError: true,
        clearValidation: true,
        conflictKind: BookingConflictKind.none,
        clearConflictSnapshot: true,
      ),
    );
    try {
      final page = await _repository.getProviderScheduleForMonth(
        year: requestedMonth.year,
        month: requestedMonth.month,
      );
      if (isClosed || loadGeneration != _scheduleLoadGeneration) return;
      final nextCursor = page.nextCursor;
      final hasNextCursor = nextCursor != null && nextCursor.isNotEmpty;
      if (page.hasMore) {
        if (!hasNextCursor || !_scheduleVisitedCursors.add(nextCursor)) {
          throw const FormatException('مؤشر صفحات الجدول غير صالح.');
        }
      }
      emit(
        state.copyWith(
          isLoading: false,
          scheduleBookings: _orderedSchedule(page.items),
          scheduleNextCursor: page.hasMore ? nextCursor : null,
          clearScheduleNextCursor: !page.hasMore || !hasNextCursor,
          scheduleHasMore: page.hasMore && hasNextCursor,
        ),
      );
    } catch (e) {
      if (isClosed || loadGeneration != _scheduleLoadGeneration) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> loadMoreSchedule() async {
    final monthAnchor = _scheduleMonthAnchor;
    final requestedCursor = state.scheduleNextCursor;
    if (!state.scheduleHasMore ||
        state.isLoadingMoreSchedule ||
        requestedCursor == null ||
        monthAnchor == null) {
      return;
    }
    final loadGeneration = _scheduleLoadGeneration;
    emit(state.copyWith(isLoadingMoreSchedule: true, clearError: true));
    try {
      final page = await _repository.getProviderScheduleForMonth(
        year: monthAnchor.year,
        month: monthAnchor.month,
        cursor: requestedCursor,
      );
      if (isClosed ||
          loadGeneration != _scheduleLoadGeneration ||
          state.scheduleNextCursor != requestedCursor) {
        return;
      }
      final nextCursor = page.nextCursor;
      final hasNextCursor = nextCursor != null && nextCursor.isNotEmpty;
      if (page.hasMore) {
        if (!hasNextCursor || !_scheduleVisitedCursors.add(nextCursor)) {
          emit(
            state.copyWith(
              isLoadingMoreSchedule: false,
              scheduleBookings: _orderedSchedule(
                _mergePage(state.scheduleBookings, page.items),
              ),
              clearScheduleNextCursor: true,
              scheduleHasMore: false,
              errorMessage:
                  'تعذر تحميل بقية جدول المواعيد. حدّث الجدول وحاول مرة أخرى.',
            ),
          );
          return;
        }
      }
      emit(
        state.copyWith(
          isLoadingMoreSchedule: false,
          scheduleBookings: _orderedSchedule(
            _mergePage(state.scheduleBookings, page.items),
          ),
          scheduleNextCursor: page.hasMore ? nextCursor : null,
          clearScheduleNextCursor: !page.hasMore || !hasNextCursor,
          scheduleHasMore: page.hasMore && hasNextCursor,
        ),
      );
    } catch (error) {
      if (isClosed || loadGeneration != _scheduleLoadGeneration) return;
      emit(
        state.copyWith(
          isLoadingMoreSchedule: false,
          errorMessage: _friendlyErrorMessage(error),
        ),
      );
    }
  }

  List<Booking> _orderedSchedule(Iterable<Booking> bookings) {
    final result =
        _mergePage(
          const [],
          bookings.where(
            (booking) =>
                booking.status == BookingStatus.accepted ||
                booking.status == BookingStatus.onTheWay ||
                booking.status == BookingStatus.inProgress,
          ),
        )..sort((a, b) {
          final aDate = a.confirmedAppointment ?? a.requestedAppointment;
          final bDate = b.confirmedAppointment ?? b.requestedAppointment;
          final byAppointment = aDate.compareTo(bDate);
          return byAppointment != 0 ? byAppointment : a.id.compareTo(b.id);
        });
    return result;
  }

  void selectScheduleDay(DateTime day) {
    emit(
      state.copyWith(
        selectedScheduleDate: DateTime(day.year, day.month, day.day),
        clearValidation: true,
      ),
    );
  }

  Future<void> loadHistory({BookingStatus? statusFilter}) async {
    final loadGeneration = ++_historyLoadGeneration;
    final filterChanged = state.historyStatusFilter != statusFilter;
    _historyVisitedCursors.clear();
    emit(
      state.copyWith(
        isLoading: true,
        historyBookings: filterChanged ? const [] : state.historyBookings,
        isLoadingMoreHistory: false,
        clearHistoryNextCursor: true,
        historyHasMore: false,
        clearError: true,
        clearValidation: true,
        historyStatusFilter: statusFilter,
        clearHistoryFilter: statusFilter == null,
        conflictKind: BookingConflictKind.none,
      ),
    );
    try {
      final page = await _repository.getBookingHistory(
        statusFilter: statusFilter,
      );
      if (isClosed || loadGeneration != _historyLoadGeneration) return;
      final nextCursor = page.nextCursor;
      final hasNextCursor = nextCursor != null && nextCursor.isNotEmpty;
      if (page.hasMore) {
        if (!hasNextCursor || !_historyVisitedCursors.add(nextCursor)) {
          throw const FormatException('مؤشر صفحات سجل الحجوزات غير صالح.');
        }
      }
      final filtered = _orderedHistory(
        page.items.where(
          (booking) =>
              booking.status.isTerminal &&
              (statusFilter == null || booking.status == statusFilter),
        ),
      );
      emit(
        state.copyWith(
          isLoading: false,
          historyBookings: filtered,
          historyNextCursor: page.hasMore ? nextCursor : null,
          clearHistoryNextCursor: !page.hasMore || !hasNextCursor,
          historyHasMore: page.hasMore && hasNextCursor,
        ),
      );
    } catch (e) {
      if (isClosed || loadGeneration != _historyLoadGeneration) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _friendlyErrorMessage(e),
        ),
      );
    }
  }

  Future<void> loadMoreHistory() async {
    if (!state.historyHasMore ||
        state.isLoadingMoreHistory ||
        state.historyNextCursor == null) {
      return;
    }
    final loadGeneration = _historyLoadGeneration;
    final requestedCursor = state.historyNextCursor!;
    final requestedFilter = state.historyStatusFilter;
    emit(state.copyWith(isLoadingMoreHistory: true, clearError: true));
    try {
      final page = await _repository.getBookingHistory(
        statusFilter: requestedFilter,
        cursor: requestedCursor,
      );
      if (isClosed ||
          loadGeneration != _historyLoadGeneration ||
          state.historyNextCursor != requestedCursor ||
          state.historyStatusFilter != requestedFilter) {
        return;
      }
      final nextCursor = page.nextCursor;
      final hasNextCursor = nextCursor != null && nextCursor.isNotEmpty;
      final terminalItems = page.items.where(
        (booking) =>
            booking.status.isTerminal &&
            (requestedFilter == null || booking.status == requestedFilter),
      );
      if (page.hasMore) {
        if (!hasNextCursor || !_historyVisitedCursors.add(nextCursor)) {
          emit(
            state.copyWith(
              isLoadingMoreHistory: false,
              historyBookings: _orderedHistory(
                _mergePage(state.historyBookings, terminalItems),
              ),
              clearHistoryNextCursor: true,
              historyHasMore: false,
              errorMessage:
                  'تعذر تحميل بقية سجل الحجوزات. حدّث الصفحة وحاول مرة أخرى.',
            ),
          );
          return;
        }
      }
      emit(
        state.copyWith(
          isLoadingMoreHistory: false,
          historyBookings: _orderedHistory(
            _mergePage(state.historyBookings, terminalItems),
          ),
          historyNextCursor: page.hasMore ? nextCursor : null,
          clearHistoryNextCursor: !page.hasMore || !hasNextCursor,
          historyHasMore: page.hasMore && hasNextCursor,
        ),
      );
    } catch (error) {
      if (isClosed || loadGeneration != _historyLoadGeneration) return;
      emit(
        state.copyWith(
          isLoadingMoreHistory: false,
          errorMessage: _friendlyErrorMessage(error),
        ),
      );
    }
  }

  List<Booking> _orderedHistory(Iterable<Booking> bookings) {
    final result = bookings.toList()
      ..sort((a, b) {
        final aAppointment = a.confirmedAppointment ?? a.requestedAppointment;
        final bAppointment = b.confirmedAppointment ?? b.requestedAppointment;
        final byAppointment = bAppointment.compareTo(aAppointment);
        return byAppointment != 0 ? byAppointment : a.id.compareTo(b.id);
      });
    return result;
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
      if (isClosed) return;
      // Keep every list in step with the refreshed aggregate: a booking
      // that turned terminal leaves the active list / provider inbox and
      // joins history instead of lingering as a stale card.
      emit(
        state.copyWith(
          selectedBooking: state.selectedBooking?.id == bookingId
              ? fresh
              : state.selectedBooking,
          clearError: true,
          activeBookings: _updateList(
            state.activeBookings,
            fresh,
            include: fresh.status.isActive,
          ),
          requests: _updateList(
            state.requests,
            fresh,
            include: fresh.status.isProviderRequestInbox,
          ),
          scheduleBookings: _updateList(
            state.scheduleBookings,
            fresh,
            include: fresh.status.isScheduled,
          ),
          historyBookings: _orderedHistory(
            _updateList(
              state.historyBookings,
              fresh,
              include:
                  fresh.status.isTerminal &&
                  (state.historyStatusFilter == null ||
                      fresh.status == state.historyStatusFilter),
              addIfMissing: true,
            ),
          ),
        ),
      );
    } catch (_) {
      if (isClosed) return;
      // Keep the last rendered snapshot, but tell the user it may be stale
      // instead of failing silently.
      emit(
        state.copyWith(
          errorMessage: 'تعذر تحديث تفاصيل الحجز، قد تكون البيانات المعروضة قديمة. حاول مرة أخرى.',
        ),
      );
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
      signature: _mutationSignature('acceptOffer', {
        'bookingId': booking.id,
        'offerId': offerId,
        'expectedVersion': booking.version,
      }),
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
    final minPrice = booking.startingPricePiastres > 0
        ? booking.startingPricePiastres
        : 1;
    if (amountPiastres < minPrice) {
      emit(
        state.copyWith(
          validationMessage: booking.startingPricePiastres > 0
              ? 'يجب أن يكون العرض ${formatPiastresAsEgp(booking.startingPricePiastres)} على الأقل.'
              : 'يجب إدخال قيمة عرض صحيحة أكبر من صفر.',
        ),
      );
      return;
    }
    await _runMutation(
      booking: booking,
      signature: _mutationSignature('counterOffer', {
        'bookingId': booking.id,
        'amountPiastres': amountPiastres,
        'expectedVersion': booking.version,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
      }),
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
      signature: _mutationSignature('proposeAppointment', {
        'bookingId': booking.id,
        'appointmentAt': proposedAt.toUtc().toIso8601String(),
        'expectedVersion': booking.version,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
      }),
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
      signature: _mutationSignature('respondToAppointment', {
        'bookingId': booking.id,
        'proposalId': proposalId,
        'accept': accept,
        'expectedVersion': booking.version,
      }),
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
      signature: _mutationSignature('requestClarification', {
        'bookingId': booking.id,
        'expectedVersion': booking.version,
        'text': cleanText.isEmpty ? null : cleanText,
        'mediaAssetIds': mediaAssetIds,
      }),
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
      signature: _mutationSignature('respondToClarification', {
        'bookingId': booking.id,
        'clarificationId': clarificationId,
        'expectedVersion': booking.version,
        'text': cleanText.isEmpty ? null : cleanText,
        'mediaAssetIds': mediaIds,
      }),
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
      signature: _mutationSignature('rejectBooking', {
        'bookingId': booking.id,
        'expectedVersion': booking.version,
        'reasonCode': reason.code,
        'details': details?.trim().isEmpty == true ? null : details?.trim(),
      }),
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
      signature: _mutationSignature('cancelBooking', {
        'bookingId': booking.id,
        'expectedVersion': booking.version,
        'reasonCode': reason.code,
        'details': details?.trim().isEmpty == true ? null : details?.trim(),
      }),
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
      signature: _mutationSignature('transitionStatus', {
        'bookingId': booking.id,
        'expectedVersion': booking.version,
        'status': targetStatus.wireValue,
      }),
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
    required String signature,
    required Future<Booking> Function(String idempotencyKey) action,
  }) async {
    final key = _idempotencyKeyFor(signature);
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
      _pendingMutationKeys.remove(signature);
      emit(
        state.copyWith(
          isSubmitting: false,
          selectedBooking: updated,
          activeBookings: _updateList(
            state.activeBookings,
            updated,
            include: updated.status.isActive,
          ),
          requests: _updateList(
            state.requests,
            updated,
            include: updated.status.isProviderRequestInbox,
          ),
          scheduleBookings: _updateList(
            state.scheduleBookings,
            updated,
            include: updated.status.isScheduled,
          ),
          historyBookings: _orderedHistory(
            _updateList(
              state.historyBookings,
              updated,
              include:
                  updated.status.isTerminal &&
                  (state.historyStatusFilter == null ||
                      updated.status == state.historyStatusFilter),
            ),
          ),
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

  List<Booking> _updateList(
    List<Booking> items,
    Booking updated, {
    required bool include,
    bool addIfMissing = false,
  }) {
    if (!include) {
      return items.where((booking) => booking.id != updated.id).toList();
    }
    if (addIfMissing && !items.any((booking) => booking.id == updated.id)) {
      return [...items, updated];
    }
    return _replaceInList(items, updated);
  }

  String _idempotencyKeyFor(String signature) {
    return _pendingMutationKeys.putIfAbsent(
      signature,
      RequestOptions.generateIdempotencyKey,
    );
  }

  String _mutationSignature(String operation, Map<String, Object?> payload) =>
      '$operation:${jsonEncode(payload)}';

  String _friendlyErrorMessage(Object error) {
    if (error is ApiException) {
      return error.message.isNotEmpty
          ? error.message
          : 'تعذر إتمام الطلب، حاول مرة أخرى.';
    }
    return 'حدث خطأ غير متوقع، حاول مرة أخرى.';
  }
}
