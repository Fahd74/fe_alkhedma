import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';

class BookingRemoteDataSource implements BookingRepository {
  BookingRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<Booking>> getProviderBookingRequests({String? cursor}) async {
    return _fetchBookingList(
      path: '/api/v1/bookings/me/active',
      queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<List<Booking>> getProviderScheduleForMonth({
    required int year,
    required int month,
    String? cursor,
  }) async {
    final formattedMonth =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    return _fetchBookingList(
      path: '/api/v1/bookings/me/schedule',
      queryParameters: {
        'month': formattedMonth,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<List<Booking>> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    return _fetchBookingList(
      path: '/api/v1/bookings/me/history',
      queryParameters: {
        if (statusFilter != null) 'status': statusFilter.wireValue,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    final response = await _apiClient.get(
      '/api/v1/bookings/$bookingId',
    );
    return _bookingFromMap(_extractBookingMap(_asMap(response)));
  }

  @override
  Future<Booking> acceptPriceOffer({
    required String bookingId,
    required String offerId,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/offers/$offerId/accept',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {'expectedVersion': expectedVersion},
    );
  }

  @override
  Future<Booking> submitCounterOffer({
    required String bookingId,
    required int amountPiastres,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/offers',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        'amountPiastres': amountPiastres,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
  }

  @override
  Future<Booking> proposeAppointment({
    required String bookingId,
    required DateTime proposedAt,
    required int expectedVersion,
    required String idempotencyKey,
    String? note,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/appointment-proposals',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        'appointmentAt': proposedAt.toUtc().toIso8601String(),
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
  }

  @override
  Future<Booking> respondToAppointmentProposal({
    required String bookingId,
    required String proposalId,
    required bool accept,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    final action = accept ? 'accept' : 'decline';
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/appointment-proposals/$proposalId/$action',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {'expectedVersion': expectedVersion},
    );
  }

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaAssetIds = const [],
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/clarifications',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        if (text != null && text.isNotEmpty) 'text': text,
        if (mediaAssetIds.isNotEmpty) 'mediaAssetIds': mediaAssetIds,
      },
    );
  }

  @override
  Future<Booking> rejectBooking({
    required String bookingId,
    required BookingRejectionReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/reject',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        'reasonCode': reason.code,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }

  @override
  Future<Booking> cancelBooking({
    required String bookingId,
    required BookingCancellationReason reason,
    required int expectedVersion,
    required String idempotencyKey,
    String? details,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/cancel',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        'reasonCode': reason.code,
        if (details != null && details.isNotEmpty) 'details': details,
      },
    );
  }

  @override
  Future<Booking> transitionExecutionStatus({
    required String bookingId,
    required BookingStatus targetStatus,
    required int expectedVersion,
    required String idempotencyKey,
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/status-transitions',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
        'status': targetStatus.wireValue,
      },
    );
  }

  Future<Booking> _postBookingAction({
    required String path,
    required int expectedVersion,
    required String idempotencyKey,
    Map<String, dynamic>? body,
  }) async {
    final response = await _apiClient.post(
      path,
      body: body ?? const <String, dynamic>{},
      options: RequestOptions(
        expectedVersion: expectedVersion,
        idempotencyKey: _ensureUuidIdempotencyKey(idempotencyKey),
        headers: {
          'If-Match': '"$expectedVersion"',
          'X-Expected-Version': expectedVersion.toString(),
        },
      ),
    );
    return _bookingFromMap(_extractBookingMap(_asMap(response)));
  }

  Future<List<Booking>> _fetchBookingList({
    required String path,
    required Map<String, dynamic> queryParameters,
  }) async {
    final response = await _apiClient.get(
      path,
      options: RequestOptions(queryParameters: queryParameters),
    );
    final rawList = _extractList(response);
    return _mapBookingList(rawList);
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );

  String _ensureUuidIdempotencyKey(String candidate) {
    final trimmed = candidate.trim();
    if (_uuidPattern.hasMatch(trimmed)) {
      return trimmed;
    }
    return RequestOptions.generateIdempotencyKey();
  }

  Map<String, dynamic>? _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return {
        for (final entry in data.entries) entry.key.toString(): entry.value,
      };
    }
    return null;
  }

  Map<String, dynamic> _extractBookingMap(Map<String, dynamic>? data) {
    if (data == null) return const <String, dynamic>{};
    final nested = _asMap(data['data'] ?? data['booking']);
    return nested ?? data;
  }

  List<dynamic> _extractList(dynamic data) {
    final map = _asMap(data);
    if (data is List<dynamic>) return data;
    if (map == null) return const <dynamic>[];
    final candidate = map['items'] ?? map['data'] ?? map['bookings'];
    if (candidate is List<dynamic>) return candidate;
    final candidateMap = _asMap(candidate);
    if (candidateMap != null) {
      final inner = candidateMap['items'] ?? candidateMap['bookings'];
      if (inner is List<dynamic>) return inner;
    }
    return const <dynamic>[];
  }

  Booking _bookingFromMap(Map<String, dynamic> json) {
    final now = DateTime.now().toUtc();
    DateTime parseDate(dynamic raw, DateTime fallback) {
      if (raw is DateTime) return raw;
      if (raw is String && raw.isNotEmpty) {
        return DateTime.tryParse(raw) ?? fallback;
      }
      return fallback;
    }

    DateTime? parseNullableDate(dynamic raw) {
      if (raw is DateTime) return raw;
      if (raw is String && raw.isNotEmpty) {
        return DateTime.tryParse(raw);
      }
      return null;
    }

    int parseInt(dynamic raw, int fallback) {
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
      if (raw is String) return int.tryParse(raw) ?? fallback;
      return fallback;
    }

    bool parseBool(dynamic raw, bool fallback) {
      if (raw is bool) return raw;
      if (raw is String) {
        if (raw.toLowerCase() == 'true') return true;
        if (raw.toLowerCase() == 'false') return false;
      }
      return fallback;
    }

    final startingPrice = parseInt(
      json['startingPricePiastres'] ?? json['starting_price_piastres'],
      0,
    );
    final currentPrice = parseInt(
      json['currentPricePiastres'] ?? json['current_price_piastres'],
      startingPrice,
    );

    return Booking(
      id: (json['id'] ?? json['bookingId'] ?? json['booking_id'] ?? '').toString(),
      version: parseInt(json['version'], 1),
      status: BookingStatus.fromWire(json['status']?.toString()),
      serviceCategory: (json['serviceCategory'] ?? json['service_category'] ?? '').toString(),
      customerName: (json['customerName'] ?? json['customer_name'] ?? '').toString(),
      providerName: (json['providerName'] ?? json['provider_name'] ?? '').toString(),
      problemSummary: (json['problemSummary'] ?? json['problem_summary'] ?? '').toString(),
      startingPricePiastres: startingPrice,
      currentPricePiastres: currentPrice,
      isPriceAgreed: parseBool(
        json['isPriceAgreed'] ?? json['is_price_agreed'],
        false,
      ),
      isAppointmentAgreed: parseBool(
        json['isAppointmentAgreed'] ?? json['is_appointment_agreed'],
        false,
      ),
      requestedAppointment: parseDate(
        json['requestedAppointment'] ?? json['requested_appointment'],
        now,
      ),
      confirmedAppointment: parseNullableDate(
        json['confirmedAppointment'] ?? json['confirmed_appointment'],
      ),
      updatedAt: parseDate(
        json['updatedAt'] ?? json['updated_at'],
        now,
      ),
      serviceAddress: (json['serviceAddress'] ?? json['service_address'])?.toString(),
      hasProviderResponded: parseBool(
        json['hasProviderResponded'] ?? json['has_provider_responded'],
        false,
      ),
      cancellationReasonCode:
          (json['cancellationReasonCode'] ?? json['cancellation_reason_code'])?.toString(),
      cancellationDetails:
          (json['cancellationDetails'] ?? json['cancellation_details'])?.toString(),
      rejectionReasonCode:
          (json['rejectionReasonCode'] ?? json['rejection_reason_code'])?.toString(),
      rejectionDetails:
          (json['rejectionDetails'] ?? json['rejection_details'])?.toString(),
    );
  }

  List<Booking> _mapBookingList(List<dynamic> rawList) {
    final result = <Booking>[];
    for (final item in rawList) {
      final map = _asMap(item);
      if (map != null) {
        result.add(_bookingFromMap(map));
      }
    }
    return result;
  }
}
