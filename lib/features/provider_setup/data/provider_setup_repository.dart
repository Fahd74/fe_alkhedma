import '../../../core/config/reference_catalogue.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exceptions.dart';
import '../domain/provider_setup_data.dart';
import '../domain/provider_setup_validator.dart';

abstract interface class ProviderSetupRepository {
  Future<ProviderSetupData> load();
  Future<void> saveSection(
    ProviderSetupSection section,
    ProviderSetupData data,
  );
}

abstract interface class ProviderSetupRemoteDataSource {
  Future<Map<String, dynamic>> read(String path, {bool missingIsEmpty = false});
  Future<Map<String, dynamic>> patch(String path, Map<String, Object?> body);
  Future<Map<String, dynamic>> put(String path, Map<String, Object?> body);
}

class ApiProviderSetupDataSource implements ProviderSetupRemoteDataSource {
  const ApiProviderSetupDataSource(this._client);

  final ApiClient _client;

  @override
  Future<Map<String, dynamic>> read(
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
  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, Object?> body,
  ) async => _dataMap(await _client.patch(path, body: body));

  @override
  Future<Map<String, dynamic>> put(
    String path,
    Map<String, Object?> body,
  ) async => _dataMap(await _client.put(path, body: body));

  static Map<String, dynamic> _dataMap(Object? response) {
    if (response is Map<String, dynamic> && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw const FormatException('استجابة الخادم غير متوافقة مع العقد.');
  }
}

class ApiProviderSetupRepository implements ProviderSetupRepository {
  const ApiProviderSetupRepository({
    required ProviderSetupRemoteDataSource remote,
    required ReferenceCatalogue catalogue,
  }) : _remote = remote,
       _catalogue = catalogue;

  final ProviderSetupRemoteDataSource _remote;
  final ReferenceCatalogue _catalogue;

  @override
  Future<ProviderSetupData> load() async {
    final results = await Future.wait([
      _remote.read('/api/v1/accounts/me'),
      _remote.read('/api/v1/accounts/me/profile'),
      _remote.read('/api/v1/provider-services/me', missingIsEmpty: true),
      _remote.read('/api/v1/provider-coverage/me', missingIsEmpty: true),
      _remote.read('/api/v1/provider-schedule/me', missingIsEmpty: true),
    ]);
    final account = results[0];
    final profile = results[1];
    final service = results[2];
    final coverage = results[3];
    final schedule = results[4];
    final categories = _catalogue.serviceCategories
        .map((item) => item.id)
        .toSet();
    final categoryId = service['serviceCategoryId'];
    final rawPeriods = _firstPeriods(schedule['workingDays']);

    return ProviderSetupData(
      fullName: _string(account['fullName']),
      email: _string(account['email']),
      profilePictureMediaAssetId:
          account['profilePictureMediaAssetId'] is String
          ? account['profilePictureMediaAssetId'] as String
          : null,
      bio: _string(profile['bio']),
      yearsOfExperience: _string(profile['yearsOfExperience']),
      serviceCategoryId: categoryId is String && categories.contains(categoryId)
          ? categoryId
          : null,
      startingPriceEgp: _toEgp(service['startingPricePiastres']),
      governorateIds: _stringSet(coverage['governorateIds']),
      weekdays: _weekdaySet(schedule['workingDays']),
      periods: schedule.isEmpty
          ? const [WorkingPeriod(startTime: '10:00', endTime: '20:00')]
          : rawPeriods,
    );
  }

  @override
  Future<void> saveSection(
    ProviderSetupSection section,
    ProviderSetupData data,
  ) async {
    switch (section) {
      case ProviderSetupSection.profile:
        await _remote.patch('/api/v1/accounts/me', {
          'fullName': data.fullName.trim(),
        });
        try {
          await _remote.patch('/api/v1/accounts/me/profile', {
            'bio': data.bio.trim().isEmpty ? null : data.bio.trim(),
            'yearsOfExperience': data.yearsOfExperience.trim().isEmpty
                ? null
                : data.yearsValue,
          });
        } on ApiException catch (error) {
          throw ApiException(
            message:
                'تم حفظ الاسم، لكن تعذر تأكيد حفظ بقية بيانات الملف. راجع النبذة وسنوات الخبرة قبل إعادة المحاولة.',
            statusCode: error.statusCode,
            code: error.code,
            fieldErrors: error.fieldErrors,
            isTimeout: error.isTimeout,
            isNetworkError: error.isNetworkError,
          );
        }
      case ProviderSetupSection.service:
        await _remote.put('/api/v1/provider-services/me', {
          'serviceCategoryId': data.serviceCategoryId,
          'startingPricePiastres': data.startingPricePiastres,
        });
      case ProviderSetupSection.coverage:
        await _remote.put('/api/v1/provider-coverage/me', {
          'governorateIds': data.governorateIds.toList()..sort(),
        });
      case ProviderSetupSection.schedule:
        await _remote.put('/api/v1/provider-schedule/me', {
          'workingDays': data.workingDaysPayload,
        });
    }
  }

  static String _string(Object? value) => value == null ? '' : value.toString();

  static String _toEgp(Object? value) {
    final piastres = value is int ? value : int.tryParse('$value');
    if (piastres == null) return '';
    return (piastres / 100).toStringAsFixed(piastres % 100 == 0 ? 0 : 2);
  }

  static Set<String> _stringSet(Object? value) =>
      value is List ? value.whereType<String>().toSet() : <String>{};

  static Set<int> _weekdaySet(Object? value) => value is List
      ? value
            .whereType<Map>()
            .map((day) => day['weekday'])
            .whereType<int>()
            .toSet()
      : <int>{};

  static List<WorkingPeriod> _firstPeriods(Object? value) {
    if (value is! List) return const [];
    for (final day in value.whereType<Map>()) {
      final periods = day['periods'];
      if (periods is List && periods.isNotEmpty) {
        return periods
            .whereType<Map>()
            .map(
              (period) => WorkingPeriod(
                startTime: _string(period['startTime']),
                endTime: _string(period['endTime']),
              ),
            )
            .toList();
      }
    }
    return const [];
  }
}
