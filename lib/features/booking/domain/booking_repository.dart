import 'booking_models.dart';

abstract interface class BookingRepository {
  Future<List<Booking>> getActiveBookings({String? cursor});

  Future<List<Booking>> getProviderBookingRequests({String? cursor});

  Future<List<Booking>> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  });

  Future<List<Booking>> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  });

  Future<Booking> getBookingDetails(String bookingId);

  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  });

  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  });

  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  });

  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  });

  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  });

  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  });

  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  });

  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  });

  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  });
}
