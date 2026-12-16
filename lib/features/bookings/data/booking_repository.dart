import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../domain/booking_data.dart';

abstract interface class BookingRepository {
  Future loadBookings();
  Future createBooking(BookingData booking);

  Future submitPriceOffer({
    required String bookingId,
    required int expectedVersion,
    required int pricePiastres,
    String note = '',
  });

  Future proposeAppointment({
    required String bookingId,
    required int expectedVersion,
    required String scheduledAt,
    String note = '',
  });

  Future requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String prompt,
  });

  Future replyClarification({
    required String bookingId,
    required int expectedVersion,
    required String reply,
  });

  Future rejectBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  });

  Future cancelBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  });

  Future updateExecutionStatus({
    required String bookingId,
    required int expectedVersion,
    required String nextStatus,
  });
}

abstract interface class BookingRemoteDataSource {
  Future readMap(String path, {bool missingIsEmpty = false});
  Future post(String path, Map body);
}

class ApiBookingDataSource implements BookingRemoteDataSource {
  const ApiBookingDataSource(this._client);

  final ApiClient _client;

  @override
  Future readMap(
    String path, {
    bool missingIsEmpty = false,
  }) async {
    try {
      final response = await _client.get(path);
      return _dataMap(response);
    } on ApiException catch (error) {
      if (missingIsEmpty && error.isNotFound) return const {};
      rethrow;
    }
  }

  @override
  Future post(
    String path,
    Map body,
  ) async => _dataMap(await _client.post(path, body: body));

  static Map _dataMap(Object? response) {
    if (response is Map && response['data'] is Map) {
      return Map.from(response['data'] as Map);
    }
    if (response is Map && response['data'] is List) {
      return {'items': response['data']};
    }
    throw const FormatException('استجابة الخادم غير متوافقة مع العقد.');
  }
}

class ApiBookingRepository implements BookingRepository {
  const ApiBookingRepository({required BookingRemoteDataSource remote})
    : _remote = remote;

  final BookingRemoteDataSource _remote;

  @override
  Future loadBookings() async {
    final map = await _remote.readMap('/api/v1/bookings/me', missingIsEmpty: true);
    final rawItems = map is Map ? map['items'] : null;
    if (rawItems is! List) return [];
    final result = [];
    for (final entry in rawItems) {
      if (entry is Map) {
        result.add(_fromMap(entry));
      }
    }
    return result;
  }

  @override
  Future createBooking(BookingData booking) async {
    final created = await _remote.post('/api/v1/bookings', {
      'serviceName': booking.serviceName.trim(),
      'providerName': booking.providerName.trim(),
      'customerName': booking.customerName.trim(),
      'serviceCategory': booking.serviceCategory.trim(),
      'serviceAddress': booking.serviceAddress.trim(),
      'scheduledAt': booking.scheduledAt.trim(),
      'status': booking.status,
      'offeredPricePiastres': booking.offeredPricePiastres,
      'notes': booking.notes.trim().isEmpty ? null : booking.notes.trim(),
    });
    return _fromMap(created as Map);
  }

  @override
  Future submitPriceOffer({
    required String bookingId,
    required int expectedVersion,
    required int pricePiastres,
    String note = '',
  }) async {
    final updated = await _remote.post('/api/v1/bookings/$bookingId/offers', {
      'expectedVersion': expectedVersion,
      'pricePiastres': pricePiastres,
      'note': note.trim().isEmpty ? null : note.trim(),
    });
    return _fromMap(updated as Map);
  }

  @override
  Future proposeAppointment({
    required String bookingId,
    required int expectedVersion,
    required String scheduledAt,
    String note = '',
  }) async {
    final updated = await _remote.post(
      '/api/v1/bookings/$bookingId/appointment-proposals',
      {
        'expectedVersion': expectedVersion,
        'scheduledAt': scheduledAt.trim(),
        'note': note.trim().isEmpty ? null : note.trim(),
      },
    );
    return _fromMap(updated as Map);
  }

  @override
  Future requestClarification({
    required String bookingId,
    required int expectedVersion,
    required String prompt,
  }) async {
    final updated = await _remote.post(
      '/api/v1/bookings/$bookingId/clarifications',
      {
        'expectedVersion': expectedVersion,
        'prompt': prompt.trim(),
      },
    );
    return _fromMap(updated as Map);
  }

  @override
  Future replyClarification({
    required String bookingId,
    required int expectedVersion,
    required String reply,
  }) async {
    final updated = await _remote.post(
      '/api/v1/bookings/$bookingId/clarifications/reply',
      {
        'expectedVersion': expectedVersion,
        'reply': reply.trim(),
      },
    );
    return _fromMap(updated as Map);
  }

  @override
  Future rejectBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  }) async {
    final updated = await _remote.post('/api/v1/bookings/$bookingId/reject', {
      'expectedVersion': expectedVersion,
      'reason': reason.trim(),
      'details': details.trim().isEmpty ? null : details.trim(),
    });
    return _fromMap(updated as Map);
  }

  @override
  Future cancelBooking({
    required String bookingId,
    required int expectedVersion,
    required String reason,
    String details = '',
  }) async {
    final updated = await _remote.post('/api/v1/bookings/$bookingId/cancel', {
      'expectedVersion': expectedVersion,
      'reason': reason.trim(),
      'details': details.trim().isEmpty ? null : details.trim(),
    });
    return _fromMap(updated as Map);
  }

  @override
  Future updateExecutionStatus({
    required String bookingId,
    required int expectedVersion,
    required String nextStatus,
  }) async {
    final updated = await _remote.post(
      '/api/v1/bookings/$bookingId/status-transitions',
      {
        'expectedVersion': expectedVersion,
        'status': nextStatus.trim(),
      },
    );
    return _fromMap(updated as Map);
  }

  static BookingData _fromMap(Map raw) {
    return BookingData(
      id: _string(raw['id']),
      serviceName: _string(raw['serviceName']),
      providerName: _string(raw['providerName']),
      customerName: _string(raw['customerName']),
      serviceCategory: _string(raw['serviceCategory']),
      serviceAddress: _string(raw['serviceAddress']),
      scheduledAt: _string(raw['scheduledAt']),
      proposedScheduledAt: _string(raw['proposedScheduledAt']),
      confirmedScheduledAt: _string(raw['confirmedScheduledAt']),
      status: raw['status'] is String && (raw['status'] as String).isNotEmpty
          ? raw['status'] as String
          : 'pending',
      notes: _string(raw['notes']),
      version: _intOrDefault(raw['version'], 1),
      offeredPricePiastres: _intOrNull(raw['offeredPricePiastres']),
      agreedPricePiastres: _intOrNull(raw['agreedPricePiastres']),
      clarificationPrompt: _string(raw['clarificationPrompt']),
      clarificationReply: _string(raw['clarificationReply']),
      cancellationReason: _string(raw['cancellationReason']),
      rejectionReason: _string(raw['rejectionReason']),
    );
  }

  static String _string(Object? value) => value == null ? '' : value.toString();

  static int _intOrDefault(Object? value, int fallback) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static int? _intOrNull(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }
}
