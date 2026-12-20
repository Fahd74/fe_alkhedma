import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../domain/booking_models.dart';
import '../domain/booking_repository.dart';

class BookingRemoteDataSource implements BookingRepository {
  BookingRemoteDataSource(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<BookingPage> getActiveBookings({String? cursor}) async {
    return _fetchBookingPage(
      path: '/api/v1/bookings/me/active',
      queryParameters: {
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
  }

  @override
  Future<BookingPage> getProviderBookingRequests({String? cursor}) {
    return getActiveBookings(cursor: cursor);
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
    final response = await _apiClient.get('/api/v1/bookings/$bookingId');
    final booking = _bookingFromMap(_extractBookingMap(_asMap(response)));
    final records = await Future.wait([
      _apiClient.get('/api/v1/bookings/$bookingId/offers'),
      _apiClient.get('/api/v1/bookings/$bookingId/appointment-proposals'),
      _apiClient.get('/api/v1/bookings/$bookingId/clarifications'),
    ]);
    // Party display names come from #113; a failure there must not hide
    // the booking itself, so degrade to no counterpart name.
    var party = const <dynamic>[];
    try {
      party = _extractList(
        await _apiClient.post(
          '/api/v1/bookings/party-display/batch',
          body: {
            'bookingIds': [bookingId],
          },
        ),
      );
    } catch (_) {
      party = const <dynamic>[];
    }
    final display = party.isEmpty ? null : _asMap(party.first);
    final offers = _extractList(records[0]).map(_offerFromMap).toList();
    final currentOfferPrice = offers.isEmpty
        ? booking.currentPricePiastres
        : offers.last.amountPiastres;
    return booking.copyWith(
      offers: offers,
      appointmentProposals: _extractList(
        records[1],
      ).map(_appointmentProposalFromMap).toList(),
      clarifications: _extractList(
        records[2],
      ).map(_clarificationFromMap).toList(),
      counterpartDisplayName: display?['counterpartDisplayName']?.toString(),
      currentPricePiastres: booking.isPriceAgreed
          ? booking.currentPricePiastres
          : currentOfferPrice,
    );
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
      path:
          '/api/v1/bookings/$bookingId/appointment-proposals/$proposalId/$action',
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
  Future<Booking> respondToClarification({
    required String bookingId,
    required String clarificationId,
    required int expectedVersion,
    required String idempotencyKey,
    String? text,
    List<String> mediaIds = const [],
  }) async {
    return _postBookingAction(
      path:
          '/api/v1/bookings/$bookingId/clarifications/$clarificationId/response',
      expectedVersion: expectedVersion,
      idempotencyKey: idempotencyKey,
      body: {
        'expectedVersion': expectedVersion,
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
        idempotencyKey: idempotencyKey,
        headers: {
          'If-Match': '"$expectedVersion"',
          'X-Expected-Version': expectedVersion.toString(),
        },
      ),
    );
    // Mutations creating negotiation records return that record rather than a
    // Booking. Reload the aggregate after every successful command.
    _extractBookingMap(_asMap(response));
    return getBookingDetails(path.split('/')[4]);
  }

  Future<List<Booking>> _fetchBookingList({
    required String path,
    required Map<String, dynamic> queryParameters,
  }) async {
    final page = await _fetchBookingPage(
      path: path,
      queryParameters: queryParameters,
    );
    return page.items;
  }

  Future<BookingPage> _fetchBookingPage({
    required String path,
    required Map<String, dynamic> queryParameters,
  }) async {
    final response = await _apiClient.get(
      path,
      options: RequestOptions(queryParameters: queryParameters),
    );
    final pagination = _asMap(_asMap(response)?['pagination']);
    final nextCursor = pagination?['nextCursor']?.toString();
    final hasMore =
        pagination?['hasMore'] == true &&
        nextCursor != null &&
        nextCursor.isNotEmpty;
    final bookings = _mapBookingList(_extractList(response));
    if (bookings.isEmpty) {
      return BookingPage(
        items: bookings,
        nextCursor: hasMore ? nextCursor : null,
        hasMore: hasMore,
      );
    }
    // Party display names come from #113; degrade to unnamed cards rather
    // than failing the whole list when that endpoint is unavailable.
    var names = const <String, String>{};
    try {
      final displayResponse = await _apiClient.post(
        '/api/v1/bookings/party-display/batch',
        body: {'bookingIds': bookings.map((booking) => booking.id).toList()},
      );
      names = {
        for (final item in _extractList(displayResponse))
          if (_asMap(item) case final Map<String, dynamic> display)
            display['bookingId'].toString(): display['counterpartDisplayName']
                .toString(),
      };
    } catch (_) {
      names = const <String, String>{};
    }
    return BookingPage(
      items: bookings
          .map(
            (booking) => booking.copyWith(
              counterpartDisplayName: names[booking.id] ?? '',
            ),
          )
          .toList(),
      nextCursor: hasMore ? nextCursor : null,
      hasMore: hasMore,
    );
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

    final startingPrice = parseInt(json['startingPricePiastres'], 0);
    // Card price: agreed price once accepted, otherwise the latest
    // proposed offer (not the provider's starting price).
    final currentPrice = parseInt(
      json['agreedPricePiastres'] ?? json['latestProposedPricePiastres'],
      startingPrice,
    );
    final category = json['serviceCategory'];
    final serviceCategory = category is Map
        ? (category['name'] ?? '').toString()
        : (category ?? json['serviceCategoryDisplayName'] ?? '').toString();

    return Booking(
      id: (json['bookingId'] ?? '').toString(),
      version: parseInt(json['version'], 1),
      status: BookingStatus.fromWire(json['status']?.toString()),
      serviceCategory: serviceCategory,
      customerName: '',
      providerName: '',
      problemSummary: (json['problemDescription'] ?? '').toString(),
      startingPricePiastres: startingPrice,
      currentPricePiastres: currentPrice,
      isPriceAgreed: json['agreedPricePiastres'] != null,
      isAppointmentAgreed: json['confirmedAppointmentAt'] != null,
      requestedAppointment: parseDate(json['requestedAppointmentAt'], now),
      confirmedAppointment: parseNullableDate(json['confirmedAppointmentAt']),
      updatedAt: parseDate(json['updatedAt'], now),
      serviceAddress: _addressSummary(json['serviceAddress']),
      hasProviderResponded:
          json['firstProviderResponseAt'] != null ||
          json['hasProviderResponded'] == true,
    );
  }

  String? _addressSummary(dynamic raw) {
    final address = _asMap(raw);
    if (address == null) return null;
    return [
      address['governorateId'],
      address['cityArea'],
      address['street'],
      address['buildingNumber'],
      address['floorApartment'],
      address['landmark'],
    ].whereType<String>().where((part) => part.isNotEmpty).join('، ');
  }

  PriceOffer _offerFromMap(dynamic raw) {
    final json = _asMap(raw);
    if (json == null) throw const FormatException('رد العرض غير صالح.');
    return PriceOffer(
      id: (json['offerId'] ?? '').toString(),
      senderRole: (json['senderRole'] ?? '').toString(),
      amountPiastres: _requiredInt(json['amountPiastres'], 'amountPiastres'),
      note: json['note']?.toString(),
      status: (json['status'] ?? '').toString(),
      createdAt: _requiredDate(json['createdAt'], 'createdAt'),
    );
  }

  AppointmentProposal _appointmentProposalFromMap(dynamic raw) {
    final json = _asMap(raw);
    if (json == null) {
      throw const FormatException('رد الموعد المقترح غير صالح.');
    }
    return AppointmentProposal(
      id: (json['proposalId'] ?? '').toString(),
      proposedByRole: (json['proposedByRole'] ?? '').toString(),
      proposedAt: _requiredDate(json['appointmentAt'], 'appointmentAt'),
      status: (json['status'] ?? '').toString(),
      createdAt: _requiredDate(json['createdAt'], 'createdAt'),
    );
  }

  ClarificationEntry _clarificationFromMap(dynamic raw) {
    final json = _asMap(raw);
    if (json == null) throw const FormatException('رد التوضيح غير صالح.');
    return ClarificationEntry(
      id: (json['clarificationId'] ?? '').toString(),
      senderRole: json['senderRole']?.toString(),
      text: json['text']?.toString(),
      responseText: json['responseText']?.toString(),
      mediaAssetIds: (json['mediaAssetIds'] as List<dynamic>? ?? const [])
          .map((id) => id.toString())
          .toList(),
      responseMediaAssetIds:
          (json['responseMediaAssetIds'] as List<dynamic>? ?? const [])
              .map((id) => id.toString())
              .toList(),
      createdAt: _requiredDate(json['createdAt'], 'createdAt'),
      isOpen: json['status'] == 'open',
    );
  }

  int _requiredInt(dynamic value, String field) {
    if (value is int) return value;
    throw FormatException('قيمة $field في رد الخادم غير صالحة.');
  }

  DateTime _requiredDate(dynamic value, String field) {
    if (value is String) {
      final date = DateTime.tryParse(value);
      if (date != null) return date;
    }
    throw FormatException('قيمة $field في رد الخادم غير صالحة.');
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
