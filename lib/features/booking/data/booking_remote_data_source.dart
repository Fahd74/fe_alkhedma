import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';

class BookingRemoteDataSource implements BookingRepository {
  BookingRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<Booking>> getProviderBookingRequests({String? cursor}) async {
    return _fetchBookingList(
      path: '/api/v1/provider/bookings/requests',
      queryParameters: {
        'statuses': 'PENDING,CLARIFICATION',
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
    return _fetchBookingList(
      path: '/api/v1/provider/bookings/schedule',
      queryParameters: {
        'year': year,
        'month': month,
        'statuses': 'ACCEPTED,ON_THE_WAY,IN_PROGRESS',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<List<Booking>> getBookingHistory({
    BookingStatus? statusFilter,
    String? cursor,
  }) async {
    final statuses = statusFilter != null
        ? statusFilter.apiValue
        : 'COMPLETED,CANCELLED,REJECTED';
    return _fetchBookingList(
      path: '/api/v1/bookings/history',
      queryParameters: {
        'statuses': statuses,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<Booking> getBookingDetails(String bookingId) async {
    try {
      final response = await _apiClient.get>(
        '/api/v1/bookings/$bookingId',
      );
      return Booking.fromJson(_extractBookingMap(response.data));
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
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
      path: '/api/v1/bookings/$bookingId/counter-offers',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'amountPiastres': amountPiastres,
        if (note != null) 'note': note,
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
      path: '/api/v1/bookings/$bookingId/appointments/propose',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'proposedAt': proposedAt.toUtc().toIso8601String(),
        if (note != null) 'note': note,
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
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/appointments/$proposalId/respond',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {'accept': accept},
    );
  }

  @override
  Future<Booking> requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/clarifications',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        if (text != null) 'text': text,
        if (mediaIds.isNotEmpty) 'mediaAssetIds': mediaIds,
      },
    );
  }

  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) async {
    return _postBookingAction(
      path: '/api/v1/bookings/$bookingId/clarifications/$clarificationId/response',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        if (text != null) 'text': text,
        if (mediaIds.isNotEmpty) 'mediaAssetIds': mediaIds,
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
        'reasonCode': reason.apiCode,
        if (details != null) 'details': details,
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
        'reasonCode': reason.apiCode,
        if (details != null) 'details': details,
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
      path: '/api/v1/bookings/$bookingId/status',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {'targetStatus': targetStatus.apiValue},
    );
  }

  Future<Booking> _postBookingAction({
    required String path,
    required int expectedVersion,
    required String idempotencyKey,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _apiClient.post>(
        path,
        data: body ?? const <String, dynamic>{},
        options: Options(
          headers: {
            'If-Match': '"$expectedVersion"',
            'X-Expected-Version': expectedVersion.toString(),
            'Idempotency-Key': idempotencyKey,
          },
        ),
      );
      return Booking.fromJson(_extractBookingMap(response.data));
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<List<Booking>> _fetchBookingList({
    required String path,
    required Map<String, dynamic> queryParameters,
  }) async {
    try {
      final response = await _apiClient.get>(
        path,
        queryParameters: queryParameters,
      );
      final rawList = _extractList(response.data);
      return rawList
          .whereType>()
          .map(Booking.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Map<String, dynamic> _extractBookingMap(Map<String, dynamic>? data) {
    if (data == null) return const <String, dynamic>{};
    final nested = data['data'] ?? data['booking'];
    if (nested is Map<String, dynamic>) return nested;
    return data;
  }

  List<dynamic> _extractList(Map<String, dynamic>? data) {
    if (data == null) return const <dynamic>[];
    final candidate = data['items'] ?? data['data'] ?? data['bookings'];
    if (candidate is List<dynamic>) return candidate;
    if (candidate is Map<String, dynamic>) {
      final inner = candidate['items'] ?? candidate['bookings'];
      if (inner is List<dynamic>) return inner;
    }
    return const <dynamic>[];
  }

  ApiException _mapDioException(DioException e) {
    final responseData = e.response?.data;
    String? code;
    String message = e.message ?? 'تعذر الاتصال بالخادم.';
    if (responseData is Map<String, dynamic>) {
      code = (responseData['code'] ?? responseData['errorCode'])?.toString();
      final serverMessage = responseData['message'] ?? responseData['error'];
      if (serverMessage != null && serverMessage.toString().isNotEmpty) {
        message = serverMessage.toString();
      }
    }
    return ApiException(
      message: message,
      statusCode: e.response?.statusCode,
      code: code,
    );
  }
}
