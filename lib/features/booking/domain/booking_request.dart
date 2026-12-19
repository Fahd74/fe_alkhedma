class BookingAddress {
  const BookingAddress({
    required this.governorateId,
    required this.cityArea,
    required this.street,
    required this.buildingNumber,
    this.floorApartment = '',
    this.landmark = '',
  });

  final String governorateId;
  final String cityArea;
  final String street;
  final String buildingNumber;
  final String floorApartment;
  final String landmark;

  BookingAddress copyWith({
    String? governorateId,
    String? cityArea,
    String? street,
    String? buildingNumber,
    String? floorApartment,
    String? landmark,
  }) => BookingAddress(
    governorateId: governorateId ?? this.governorateId,
    cityArea: cityArea ?? this.cityArea,
    street: street ?? this.street,
    buildingNumber: buildingNumber ?? this.buildingNumber,
    floorApartment: floorApartment ?? this.floorApartment,
    landmark: landmark ?? this.landmark,
  );

  Map<String, dynamic> toJson() => {
    'governorateId': governorateId.trim(),
    'cityArea': cityArea.trim(),
    'street': street.trim(),
    'buildingNumber': buildingNumber.trim(),
    if (floorApartment.trim().isNotEmpty)
      'floorApartment': floorApartment.trim(),
    if (landmark.trim().isNotEmpty) 'landmark': landmark.trim(),
  };
}

class BookingRequestDraft {
  const BookingRequestDraft({
    required this.providerId,
    required this.providerServiceId,
    this.problemDescription = '',
    this.initialOfferEgp = '',
    this.initialOfferNote = '',
    this.requestedAppointmentAt,
    this.mediaAssetIds = const [],
    this.draftMediaContentType,
    this.draftMediaSourceName,
    this.serviceAddress,
  });

  final String providerId;
  final String providerServiceId;
  final String problemDescription;
  final String initialOfferEgp;
  final String initialOfferNote;
  final DateTime? requestedAppointmentAt;
  final List<String> mediaAssetIds;
  final String? draftMediaContentType;
  final String? draftMediaSourceName;
  final BookingAddress? serviceAddress;

  factory BookingRequestDraft.fromJson(Map<String, dynamic> json) {
    final rawOffer = json['initialOffer'];
    final offer = rawOffer is Map
        ? Map<String, dynamic>.from(rawOffer)
        : const <String, dynamic>{};
    final rawAddress = json['serviceAddress'];
    final address = rawAddress is Map
        ? BookingAddress(
            governorateId: '${rawAddress['governorateId'] ?? ''}',
            cityArea: '${rawAddress['cityArea'] ?? ''}',
            street: '${rawAddress['street'] ?? ''}',
            buildingNumber: '${rawAddress['buildingNumber'] ?? ''}',
            floorApartment: '${rawAddress['floorApartment'] ?? ''}',
            landmark: '${rawAddress['landmark'] ?? ''}',
          )
        : null;
    final amountPiastres = offer['amountPiastres'];
    final amount = amountPiastres is int
        ? '${amountPiastres ~/ 100}.${(amountPiastres % 100).toString().padLeft(2, '0')}'
        : '';
    final rawMedia = json['mediaAssetIds'];
    return BookingRequestDraft(
      providerId: '${json['providerId'] ?? ''}',
      providerServiceId: '${json['providerServiceId'] ?? ''}',
      problemDescription: '${json['problemDescription'] ?? ''}',
      initialOfferEgp: amount,
      initialOfferNote: '${offer['note'] ?? ''}',
      requestedAppointmentAt: json['requestedAppointmentAt'] is String
          ? DateTime.tryParse(json['requestedAppointmentAt'] as String)
          : null,
      mediaAssetIds: rawMedia is List
          ? rawMedia.whereType<String>().toList()
          : const [],
      draftMediaContentType: json['draftMediaContentType'] as String?,
      draftMediaSourceName: json['draftMediaSourceName'] as String?,
      serviceAddress: address,
    );
  }

  int? get initialOfferPiastres {
    final value = initialOfferEgp.trim().replaceAll(',', '.');
    if (value.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(value);
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fraction = (match.group(2) ?? '').padRight(2, '0');
    return whole * 100 + (int.tryParse(fraction) ?? 0);
  }

  BookingRequestDraft copyWith({
    String? problemDescription,
    String? initialOfferEgp,
    String? initialOfferNote,
    DateTime? requestedAppointmentAt,
    List<String>? mediaAssetIds,
    String? draftMediaContentType,
    String? draftMediaSourceName,
    BookingAddress? serviceAddress,
    bool clearServiceAddress = false,
  }) => BookingRequestDraft(
    providerId: providerId,
    providerServiceId: providerServiceId,
    problemDescription: problemDescription ?? this.problemDescription,
    initialOfferEgp: initialOfferEgp ?? this.initialOfferEgp,
    initialOfferNote: initialOfferNote ?? this.initialOfferNote,
    requestedAppointmentAt:
        requestedAppointmentAt ?? this.requestedAppointmentAt,
    mediaAssetIds: mediaAssetIds ?? this.mediaAssetIds,
    draftMediaContentType: draftMediaContentType ?? this.draftMediaContentType,
    draftMediaSourceName: draftMediaSourceName ?? this.draftMediaSourceName,
    serviceAddress: clearServiceAddress
        ? null
        : serviceAddress ?? this.serviceAddress,
  );

  Map<String, dynamic> toJson() => _toJson(includeDraftMediaMetadata: true);

  Map<String, dynamic> toBookingCommandJson() =>
      _toJson(includeDraftMediaMetadata: false);

  Map<String, dynamic> _toJson({required bool includeDraftMediaMetadata}) => {
    'providerId': providerId.trim(),
    'providerServiceId': providerServiceId.trim(),
    'problemDescription': problemDescription.trim(),
    if (mediaAssetIds.isNotEmpty)
      'mediaAssetIds': List<String>.from(mediaAssetIds),
    if (includeDraftMediaMetadata && draftMediaContentType != null)
      'draftMediaContentType': draftMediaContentType,
    if (includeDraftMediaMetadata && draftMediaSourceName != null)
      'draftMediaSourceName': draftMediaSourceName,
    if (serviceAddress != null) 'serviceAddress': serviceAddress!.toJson(),
    'initialOffer': {
      'amountPiastres': initialOfferPiastres,
      if (initialOfferNote.trim().isNotEmpty) 'note': initialOfferNote.trim(),
    },
    if (requestedAppointmentAt != null)
      'requestedAppointmentAt': requestedAppointmentAt!
          .toUtc()
          .toIso8601String(),
  };
}
