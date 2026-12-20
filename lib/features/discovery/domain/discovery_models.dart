/// FL-DISC-01 domain models, parsed literally from the OpenAPI contract
/// (docs/api/openapi.json, Discovery paths). Optional fields are omitted by
/// the backend rather than sent as null, so parsing tolerates absence.
enum DiscoverySort { rating, startingPrice }

extension DiscoverySortApiValue on DiscoverySort {
  String get apiValue => switch (this) {
    DiscoverySort.rating => 'rating',
    DiscoverySort.startingPrice => 'startingPrice',
  };
}

class ProviderCardData {
  const ProviderCardData({
    required this.providerId,
    required this.providerName,
    required this.serviceCategoryId,
    required this.serviceCategoryName,
    required this.startingPricePiastres,
    required this.reviewCount,
    required this.hasReviews,
    this.profilePictureMediaAssetId,
    this.averageRating,
  });

  final String providerId;
  final String providerName;
  final String? profilePictureMediaAssetId;
  final String serviceCategoryId;
  final String serviceCategoryName;
  final int startingPricePiastres;
  final double? averageRating;
  final int reviewCount;
  final bool hasReviews;

  factory ProviderCardData.fromJson(Map<String, dynamic> json) {
    final category = json['serviceCategory'];
    final categoryMap = category is Map
        ? Map<String, dynamic>.from(category)
        : const <String, dynamic>{};
    return ProviderCardData(
      providerId: _string(json['providerId']),
      providerName: _string(json['providerName']),
      profilePictureMediaAssetId: _optionalString(
        json['profilePictureMediaAssetId'],
      ),
      serviceCategoryId: _string(categoryMap['id']),
      serviceCategoryName: _string(categoryMap['name']),
      startingPricePiastres: _int(json['startingPricePiastres']),
      averageRating: (json['averageRating'] as num?)?.toDouble(),
      reviewCount: _int(json['reviewCount']),
      hasReviews: json['hasReviews'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'providerId': providerId,
    'providerName': providerName,
    if (profilePictureMediaAssetId != null)
      'profilePictureMediaAssetId': profilePictureMediaAssetId,
    'serviceCategory': {'id': serviceCategoryId, 'name': serviceCategoryName},
    'startingPricePiastres': startingPricePiastres,
    if (averageRating != null) 'averageRating': averageRating,
    'reviewCount': reviewCount,
    'hasReviews': hasReviews,
  };
}

class WorkingPeriod {
  const WorkingPeriod({required this.startTime, required this.endTime});

  final String startTime;
  final String endTime;

  factory WorkingPeriod.fromJson(Map<String, dynamic> json) => WorkingPeriod(
    startTime: _string(json['startTime']),
    endTime: _string(json['endTime']),
  );

  Map<String, dynamic> toJson() => {'startTime': startTime, 'endTime': endTime};
}

class WorkingDay {
  const WorkingDay({required this.weekday, required this.periods});

  /// ISO weekday: 1 = Monday .. 7 = Sunday.
  final int weekday;
  final List<WorkingPeriod> periods;

  factory WorkingDay.fromJson(Map<String, dynamic> json) {
    final rawPeriods = json['periods'];
    return WorkingDay(
      weekday: _int(json['weekday']),
      periods: rawPeriods is List
          ? rawPeriods
                .whereType<Map>()
                .map(
                  (entry) =>
                      WorkingPeriod.fromJson(Map<String, dynamic>.from(entry)),
                )
                .toList(growable: false)
          : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'weekday': weekday,
    'periods': periods.map((period) => period.toJson()).toList(),
  };
}

class ProviderGovernorate {
  const ProviderGovernorate({required this.id, required this.name});

  final String id;
  final String name;

  factory ProviderGovernorate.fromJson(Map<String, dynamic> json) =>
      ProviderGovernorate(id: _string(json['id']), name: _string(json['name']));

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class ProviderDetailsData {
  const ProviderDetailsData({
    required this.providerId,
    required this.providerName,
    required this.serviceCategoryId,
    required this.startingPricePiastres,
    required this.governorates,
    required this.workingDays,
    required this.reviewCount,
    required this.hasReviews,
    this.profilePictureMediaAssetId,
    this.bio,
    this.yearsOfExperience,
    this.averageRating,
  });

  final String providerId;
  final String providerName;
  final String? profilePictureMediaAssetId;
  final String? bio;
  final int? yearsOfExperience;
  final String serviceCategoryId;
  final int startingPricePiastres;
  final List<ProviderGovernorate> governorates;
  final List<WorkingDay> workingDays;
  final double? averageRating;
  final int reviewCount;
  final bool hasReviews;

  factory ProviderDetailsData.fromJson(Map<String, dynamic> json) {
    final service = json['service'];
    final serviceMap = service is Map
        ? Map<String, dynamic>.from(service)
        : const <String, dynamic>{};
    final rawGovernorates = json['governorates'];
    final rawDays = json['workingDays'];
    return ProviderDetailsData(
      providerId: _string(json['providerId']),
      providerName: _string(json['providerName']),
      profilePictureMediaAssetId: _optionalString(
        json['profilePictureMediaAssetId'],
      ),
      bio: _optionalString(json['bio']),
      yearsOfExperience: (json['yearsOfExperience'] as num?)?.toInt(),
      serviceCategoryId: _string(serviceMap['serviceCategoryId']),
      startingPricePiastres: _int(serviceMap['startingPricePiastres']),
      governorates: rawGovernorates is List
          ? rawGovernorates
                .whereType<Map>()
                .map(
                  (entry) => ProviderGovernorate.fromJson(
                    Map<String, dynamic>.from(entry),
                  ),
                )
                .toList(growable: false)
          : const [],
      workingDays: rawDays is List
          ? rawDays
                .whereType<Map>()
                .map(
                  (entry) =>
                      WorkingDay.fromJson(Map<String, dynamic>.from(entry)),
                )
                .toList(growable: false)
          : const [],
      averageRating: (json['averageRating'] as num?)?.toDouble(),
      reviewCount: _int(json['reviewCount']),
      hasReviews: json['hasReviews'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'providerId': providerId,
    'providerName': providerName,
    if (profilePictureMediaAssetId != null)
      'profilePictureMediaAssetId': profilePictureMediaAssetId,
    if (bio != null) 'bio': bio,
    if (yearsOfExperience != null) 'yearsOfExperience': yearsOfExperience,
    'service': {
      'serviceCategoryId': serviceCategoryId,
      'startingPricePiastres': startingPricePiastres,
    },
    'governorates': governorates.map((item) => item.toJson()).toList(),
    'workingDays': workingDays.map((item) => item.toJson()).toList(),
    if (averageRating != null) 'averageRating': averageRating,
    'reviewCount': reviewCount,
    'hasReviews': hasReviews,
  };
}

/// Customer default address as returned by GET /accounts/me/profile.
class CustomerDefaultAddress {
  const CustomerDefaultAddress({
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

  static CustomerDefaultAddress? fromProfileJson(Map<String, dynamic> json) {
    final raw = json['defaultAddress'];
    if (raw is! Map) return null;
    final address = Map<String, dynamic>.from(raw);
    final governorateId = _optionalString(address['governorateId']);
    if (governorateId == null) return null;
    return CustomerDefaultAddress(
      governorateId: governorateId,
      cityArea: _string(address['cityArea']),
      street: _string(address['street']),
      buildingNumber: _string(address['buildingNumber']),
      floorApartment: _string(address['floorApartment']),
      landmark: _string(address['landmark']),
    );
  }
}

/// One page of discovery results, with cache freshness information so the UI
/// can show stale data honestly instead of presenting it as current.
class DiscoverySearchPage {
  const DiscoverySearchPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
    this.isStale = false,
    this.lastSyncedAt,
    this.refreshError,
  });

  final List<ProviderCardData> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isStale;
  final DateTime? lastSyncedAt;
  final Object? refreshError;
}

class ProviderDetailsResult {
  const ProviderDetailsResult({
    required this.details,
    this.isStale = false,
    this.lastSyncedAt,
    this.refreshError,
  });

  final ProviderDetailsData details;
  final bool isStale;
  final DateTime? lastSyncedAt;
  final Object? refreshError;
}

String _string(Object? value) => value is String ? value : '';

String? _optionalString(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;

int _int(Object? value) => (value as num?)?.toInt() ?? 0;
