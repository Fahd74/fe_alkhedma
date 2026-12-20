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
  final List<Booking> requests;
  final List<Booking> scheduleBookings;
  final List<Booking> historyBookings;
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
    this.requests = const [],
    this.scheduleBookings = const [],
    this.historyBookings = const [],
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
    List<Booking>? requests,
    List<Booking>? scheduleBookings,
    List<Booking>? historyBookings,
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
      requests: requests ?? this.requests,
      scheduleBookings: scheduleBookings ?? this.scheduleBookings,
      historyBookings: historyBookings ?? this.historyBookings,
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
