import '../domain/booking_models.dart';

enum BookingConflictKind { none, versionConflict, stateConflict }

class BookingConflictSnapshot {
  const BookingConflictSnapshot({
    required this.baseVersion,
    required this.baseStatus,
    required this.latestVersion,
    required this.latestStatus,
  });

  final int baseVersion;
  final BookingStatus baseStatus;
  final int latestVersion;
  final BookingStatus latestStatus;
}

class BookingState {
  final bool isLoading;
  final bool isSubmitting;
  final List<Booking> activeBookings;
  final String? activeNextCursor;
  final bool activeHasMore;
  final bool isLoadingMoreActive;
  final List<Booking> requests;
  final String? requestsNextCursor;
  final bool requestsHasMore;
  final bool isLoadingMoreRequests;
  final List<Booking> scheduleBookings;
  final String? scheduleNextCursor;
  final bool scheduleHasMore;
  final bool isLoadingMoreSchedule;
  final bool isLoadingMoreHistory;
  final List<Booking> historyBookings;
  final String? historyNextCursor;
  final bool historyHasMore;
  final DateTime selectedScheduleDate;
  final BookingStatus? historyStatusFilter;
  final Booking? selectedBooking;
  final String? errorMessage;
  final String? validationMessage;
  final BookingConflictKind conflictKind;
  final BookingConflictSnapshot? conflictSnapshot;

  const BookingState({
    required this.selectedScheduleDate,
    this.isLoading = false,
    this.isSubmitting = false,
    this.activeBookings = const [],
    this.activeNextCursor,
    this.activeHasMore = false,
    this.isLoadingMoreActive = false,
    this.requests = const [],
    this.requestsNextCursor,
    this.requestsHasMore = false,
    this.isLoadingMoreRequests = false,
    this.scheduleBookings = const [],
    this.scheduleNextCursor,
    this.scheduleHasMore = false,
    this.isLoadingMoreSchedule = false,
    this.isLoadingMoreHistory = false,
    this.historyBookings = const [],
    this.historyNextCursor,
    this.historyHasMore = false,
    this.historyStatusFilter,
    this.selectedBooking,
    this.errorMessage,
    this.validationMessage,
    this.conflictKind = BookingConflictKind.none,
    this.conflictSnapshot,
  });

  BookingState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    List<Booking>? activeBookings,
    String? activeNextCursor,
    bool clearActiveNextCursor = false,
    bool? activeHasMore,
    bool? isLoadingMoreActive,
    List<Booking>? requests,
    String? requestsNextCursor,
    bool clearRequestsNextCursor = false,
    bool? requestsHasMore,
    bool? isLoadingMoreRequests,
    List<Booking>? scheduleBookings,
    String? scheduleNextCursor,
    bool clearScheduleNextCursor = false,
    bool? scheduleHasMore,
    bool? isLoadingMoreSchedule,
    bool? isLoadingMoreHistory,
    List<Booking>? historyBookings,
    String? historyNextCursor,
    bool clearHistoryNextCursor = false,
    bool? historyHasMore,
    DateTime? selectedScheduleDate,
    BookingStatus? historyStatusFilter,
    bool clearHistoryFilter = false,
    Booking? selectedBooking,
    bool clearSelectedBooking = false,
    String? errorMessage,
    bool clearError = false,
    String? validationMessage,
    bool clearValidation = false,
    BookingConflictKind? conflictKind,
    BookingConflictSnapshot? conflictSnapshot,
    bool clearConflictSnapshot = false,
  }) {
    return BookingState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      activeBookings: activeBookings ?? this.activeBookings,
      activeNextCursor: clearActiveNextCursor
          ? null
          : (activeNextCursor ?? this.activeNextCursor),
      activeHasMore: activeHasMore ?? this.activeHasMore,
      isLoadingMoreActive: isLoadingMoreActive ?? this.isLoadingMoreActive,
      requests: requests ?? this.requests,
      requestsNextCursor: clearRequestsNextCursor
          ? null
          : (requestsNextCursor ?? this.requestsNextCursor),
      requestsHasMore: requestsHasMore ?? this.requestsHasMore,
      isLoadingMoreRequests:
          isLoadingMoreRequests ?? this.isLoadingMoreRequests,
      scheduleBookings: scheduleBookings ?? this.scheduleBookings,
      scheduleNextCursor: clearScheduleNextCursor
          ? null
          : (scheduleNextCursor ?? this.scheduleNextCursor),
      scheduleHasMore: scheduleHasMore ?? this.scheduleHasMore,
      isLoadingMoreSchedule:
          isLoadingMoreSchedule ?? this.isLoadingMoreSchedule,
      isLoadingMoreHistory: isLoadingMoreHistory ?? this.isLoadingMoreHistory,
      historyBookings: historyBookings ?? this.historyBookings,
      historyNextCursor: clearHistoryNextCursor
          ? null
          : (historyNextCursor ?? this.historyNextCursor),
      historyHasMore: historyHasMore ?? this.historyHasMore,
      selectedScheduleDate: selectedScheduleDate ?? this.selectedScheduleDate,
      historyStatusFilter: clearHistoryFilter
          ? null
          : (historyStatusFilter ?? this.historyStatusFilter),
      selectedBooking: clearSelectedBooking
          ? null
          : (selectedBooking ?? this.selectedBooking),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      validationMessage: clearValidation
          ? null
          : (validationMessage ?? this.validationMessage),
      conflictKind: conflictKind ?? this.conflictKind,
      conflictSnapshot: clearConflictSnapshot
          ? null
          : (conflictSnapshot ?? this.conflictSnapshot),
    );
  }
}
