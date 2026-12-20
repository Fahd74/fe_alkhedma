import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';
import 'booking_remote_data_source.dart';

class BookingRepositoryImpl implements BookingRepository {
  final BookingRemoteDataSource _remoteDataSource;

  BookingRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<Booking>> getActiveBookings({String? cursor}) {
    return _remoteDataSource.getActiveBookings(cursor: cursor);
  }

  @override
  Future<List<Booking>> getProviderBookingRequests({String? cursor}) {
    return _remoteDataSource.getProviderBookingRequests(cursor: cursor);
  }

  @override
  Future<List<Booking>> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  }) {
    return _remoteDataSource.getProviderScheduleForMonth(
      year: year,
      month: month,
      cursor: cursor,
    );
  }

  @override
  Future<List<Booking>> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) {
    return _remoteDataSource.getBookingHistory(
      statusFilter: statusFilter,
      cursor: cursor,
    );
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) {
    return _remoteDataSource.getBookingDetails(bookingId);
  }

  @override
  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  }) {
    return _remoteDataSource.acceptPriceOffer(
      bookingId: bookingId,
      offerId: offerId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) {
    return _remoteDataSource.submitCounterOffer(
      bookingId: bookingId,
      amountPiastres: amountPiastres,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      note: note,
    );
  }

  @override
  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) {
    return _remoteDataSource.proposeAppointment(
      bookingId: bookingId,
      proposedAt: proposedAt,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      note: note,
    );
  }

  @override
  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  }) {
    return _remoteDataSource.respondToAppointmentProposal(
      bookingId: bookingId,
      proposalId: proposalId,
      accept: accept,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  }) {
    return _remoteDataSource.requestClarification(
      bookingId: bookingId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      text: text,
      mediaAssetIds: mediaAssetIds,
    );
  }

  @override
  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) {
    return _remoteDataSource.respondToClarification(
      bookingId: bookingId,
      clarificationId: clarificationId,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      text: text,
      mediaIds: mediaIds,
    );
  }

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) {
    return _remoteDataSource.rejectBooking(
      bookingId: bookingId,
      reason: reason,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      details: details,
    );
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) {
    return _remoteDataSource.cancelBooking(
      bookingId: bookingId,
      reason: reason,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      details: details,
    );
  }

  @override
  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  }) {
    return _remoteDataSource.transitionExecutionStatus(
      bookingId: bookingId,
      targetStatus: targetStatus,
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
    );
  }
}
