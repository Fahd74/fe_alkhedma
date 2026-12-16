import '../domain/booking_models.dart';

enum BookingConflictKind {
  none,
  versionConflict,
  stateConflict,
}

class BookingState {
  final bool isLoading;
  final bool isSubmitting;
  final List<Booking> requests;
  final List<Booking> scheduleBookings;
  final List<Booking> historyBookings;
  final DateTime selectedScheduleDate;
  final BookingStatus? historyStatusFilter;
  final Booking? selectedBooking;
  final String? errorMessage;
  final String? validationMessage;
  final BookingConflictKind conflictKind;

  const BookingState({
    required this.selectedScheduleDate,
    this.isLoading = false,
    this.isSubmitting = false,
    this.requests = const [],
    this.scheduleBookings = const [],
    this.historyBookings = const [],
    this.historyStatusFilter,
    this.selectedBooking,
    this.errorMessage,
    this.validationMessage,
    this.conflictKind = BookingConflictKind.none,
  });

  BookingState copyWith({
    bool? isLoading,
    bool? isSubmitting,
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
  }) {
    return BookingState(
      isLoading: isLoading ?? this.isLoading,
      isSubmitting: isSubmitting ?? this.isSubmitting,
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
    );
  }
}
