import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../../../core/network/api_models.dart';
import '../domain/booking_request.dart';

abstract interface class BookingRequestRemoteDataSource {
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  });
}

class ApiBookingRequestRemoteDataSource
    implements BookingRequestRemoteDataSource {
  const ApiBookingRequestRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async {
    final response = await _client.post(
      '/api/v1/bookings',
      body: body,
      options: options,
    );
    if (response is Map<String, dynamic> && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw const FormatException('استجابة إنشاء الحجز غير متوافقة مع العقد.');
  }
}

class BookingCreationResult {
  const BookingCreationResult({
    required this.bookingId,
    required this.status,
    required this.version,
  });

  final String bookingId;
  final String status;
  final int version;

  factory BookingCreationResult.fromJson(Map<String, dynamic> json) {
    final bookingId = json['bookingId'];
    final status = json['status'];
    final version = json['version'];
    if (bookingId is! String ||
        bookingId.trim().isEmpty ||
        status is! String ||
        version is! int) {
      throw const FormatException('بيانات الحجز المنشأ غير متوافقة مع العقد.');
    }
    return BookingCreationResult(
      bookingId: bookingId,
      status: status,
      version: version,
    );
  }
}

class BookingRequestRepository {
  const BookingRequestRepository(this._remote);

  final BookingRequestRemoteDataSource _remote;

  Future<BookingCreationResult> create({
    required BookingRequestDraft draft,
    required String idempotencyKey,
  }) async {
    if (idempotencyKey.trim().isEmpty) {
      throw const ApiException(
        message: 'مفتاح الطلب مطلوب.',
        code: 'INVALID_REQUEST',
      );
    }
    final response = await _remote.create(
      draft.toBookingCommandJson(),
      options: RequestOptions(
        requiresAuth: true,
        idempotencyKey: idempotencyKey,
      ),
    );
    return BookingCreationResult.fromJson(response);
  }
}
