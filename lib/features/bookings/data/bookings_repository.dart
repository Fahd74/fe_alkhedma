import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/booking_models.dart';

abstract class BookingsRepository {
  Future<BookingItem> createBooking(CreateBookingDraft draft);
  Future<List<BookingItem>> fetchActiveBookings({int limit = 20});
  Future<List<BookingItem>> fetchHistoryBookings({
    int limit = 20,
    String? status,
  });
  Future<BookingItem> fetchBookingDetails(String bookingId);
  Future<BookingItem> sendCounterOffer({
    required String bookingId,
    required int amountPiastres,
    String? note,
    int? expectedVersion,
  });
  Future<BookingItem> decideOffer({
    required String bookingId,
    required String offerId,
    required bool accept,
    int? expectedVersion,
  });
  Future<BookingItem> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    String? note,
    int? expectedVersion,
  });
  Future<BookingItem> decideAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    int? expectedVersion,
  });
  Future<BookingItem> sendClarification({
    required String bookingId,
    required String message,
    int? expectedVersion,
  });
  Future<BookingItem> updateLifecycleStatus({
    required String bookingId,
    required BookingLifecycleStatus nextStatus,
    int? expectedVersion,
  });
}

class ApiBookingsRepository implements BookingsRepository {
  final ApiClient _apiClient;

  const ApiBookingsRepository(this._apiClient);

  @override
  Future<BookingItem> createBooking(CreateBookingDraft draft) async {
    final response = await _apiClient.post(
      '/api/v1/bookings',
      body: draft.toJson(),
      options: RequestOptions(
        idempotencyKey: RequestOptions.generateIdempotencyKey(),
      ),
    );
    final map = _extractObject(response);
    if (map.isNotEmpty) {
      return BookingItem.fromJson(map);
    }
    return BookingItem(
      id: '',
      serviceTitle: draft.serviceTitle,
      customerName: 'عميل',
      problemDescription: draft.problemDescription.trim(),
      serviceAddressSummary: draft.addressSummary,
      version: 1,
      status: BookingLifecycleStatus.pending,
      scheduledAt: draft.requestedAppointmentAt,
    );
  }

  @override
  Future<List<BookingItem>> fetchActiveBookings({int limit = 20}) async {
    final response = await _apiClient.get(
      '/api/v1/bookings/me/active',
      options: RequestOptions(queryParameters: {'limit': limit}),
    );
    return _extractBookingsList(response);
  }

  @override
  Future<List<BookingItem>> fetchHistoryBookings({
    int limit = 20,
    String? status,
  }) async {
    final query = <String, dynamic>{'limit': limit};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    final response = await _apiClient.get(
      '/api/v1/bookings/me/history',
      options: RequestOptions(queryParameters: query),
    );
    return _extractBookingsList(response);
  }

  @override
  Future<BookingItem> fetchBookingDetails(String bookingId) async {
    final response = await _apiClient.get('/api/v1/bookings/$bookingId');
    final map = _extractObject(response);
    return BookingItem.fromJson(map);
  }

  @override
  Future<BookingItem> sendCounterOffer({
    required String bookingId,
    required int amountPiastres,
    String? note,
    int? expectedVersion,
  }) async {
    final payload = <String, dynamic>{'amountPiastres': amountPiastres};
    if (note != null && note.trim().isNotEmpty) {
      payload['note'] = note.trim();
    }
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/offers',
      body: payload,
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  @override
  Future<BookingItem> decideOffer({
    required String bookingId,
    required String offerId,
    required bool accept,
    int? expectedVersion,
  }) async {
    final action = accept ? 'accept' : 'reject';
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/offers/$offerId/$action',
      body: const <String, dynamic>{},
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  @override
  Future<BookingItem> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    String? note,
    int? expectedVersion,
  }) async {
    final payload = <String, dynamic>{
      'requestedAppointmentAt': proposedAt.toUtc().toIso8601String(),
    };
    if (note != null && note.trim().isNotEmpty) {
      payload['note'] = note.trim();
    }
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/appointment-proposals',
      body: payload,
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  @override
  Future<BookingItem> decideAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    int? expectedVersion,
  }) async {
    final action = accept ? 'accept' : 'decline';
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/appointment-proposals/$proposalId/$action',
      body: const <String, dynamic>{},
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  @override
  Future<BookingItem> sendClarification({
    required String bookingId,
    required String message,
    int? expectedVersion,
  }) async {
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/clarifications',
      body: {'message': message.trim()},
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  @override
  Future<BookingItem> updateLifecycleStatus({
    required String bookingId,
    required BookingLifecycleStatus nextStatus,
    int? expectedVersion,
  }) async {
    await _apiClient.post(
      '/api/v1/bookings/$bookingId/status',
      body: {'status': nextStatus.name},
      options: _mutationOptions(expectedVersion: expectedVersion),
    );
    return fetchBookingDetails(bookingId);
  }

  RequestOptions _mutationOptions({int? expectedVersion}) {
    return RequestOptions(
      idempotencyKey: RequestOptions.generateIdempotencyKey(),
      expectedVersion: expectedVersion,
    );
  }

  List<BookingItem> _extractBookingsList(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final list =
          raw['data'] as List<dynamic>? ??
          raw['items'] as List<dynamic>? ??
          const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(BookingItem.fromJson)
          .toList();
    }
    if (raw is List<dynamic>) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(BookingItem.fromJson)
          .toList();
    }
    return const [];
  }

  Map<String, dynamic> _extractObject(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      return raw;
    }
    return const <String, dynamic>{};
  }
}




