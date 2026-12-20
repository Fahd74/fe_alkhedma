import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../../reviews/domain/review_repository.dart';
import '../domain/discovery_models.dart';
import '../domain/discovery_repository.dart';

/// Network implementation against the frozen BE-DISC-01 contract.
/// Category/governorate display names come from the local Arabic catalogue,
/// never from these endpoints.
class ApiDiscoveryRepository implements DiscoveryRepository {
  ApiDiscoveryRepository(this._apiClient, {this._reviewRepository});

  final ApiClient _apiClient;
  final ReviewRepository? _reviewRepository;

  @override
  Future<DiscoverySearchPage> searchProviders({
    required String governorateId,
    String? serviceCategoryId,
    String? name,
    DiscoverySort sortBy = DiscoverySort.rating,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    _requireId(governorateId, 'governorateId');
    final cleanName = name?.trim();
    final response = await _apiClient.get(
      '/api/v1/discovery/providers',
      options: RequestOptions(
        queryParameters: {
          'governorateId': governorateId,
          if (serviceCategoryId != null && serviceCategoryId.isNotEmpty)
            'serviceCategoryId': serviceCategoryId,
          if (cleanName != null && cleanName.isNotEmpty) 'name': cleanName,
          'sortBy': sortBy.apiValue,
          if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
          'limit': limit.clamp(1, 50),
        },
      ),
    );
    if (response is! Map) {
      throw const FormatException('Discovery search response is invalid.');
    }
    final page = PaginatedResponse<ProviderCardData>.fromJson(
      Map<String, dynamic>.from(response),
      ProviderCardData.fromJson,
    );
    return DiscoverySearchPage(
      items: page.items,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  @override
  Future<ProviderDetailsResult> getProviderDetails(
    String providerId, {
    bool forceRefresh = false,
  }) async {
    _requireId(providerId, 'providerId');
    final response = await _apiClient.get(
      '/api/v1/discovery/providers/${Uri.encodeComponent(providerId)}',
    );
    final data = _dataMap(response, 'Provider details response is invalid.');
    return ProviderDetailsResult(details: ProviderDetailsData.fromJson(data));
  }

  @override
  Future<DiscoveryReviewsPage> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    final reviews = _reviewRepository;
    if (reviews == null) {
      throw StateError('ReviewRepository is not configured.');
    }
    final page = await reviews.listProviderReviews(
      providerId: providerId,
      cursor: cursor,
      limit: limit,
    );
    return DiscoveryReviewsPage(
      items: page.items,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  @override
  Future<Uri?> resolveProfilePictureUrl(String? mediaAssetId) async {
    if (mediaAssetId == null || mediaAssetId.trim().isEmpty) return null;
    try {
      final response = await _apiClient.get(
        '/api/v1/media/${Uri.encodeComponent(mediaAssetId)}/download-url',
      );
      final data = _dataMap(response, 'Download URL response is invalid.');
      final url = data['downloadUrl'];
      return url is String ? Uri.tryParse(url) : null;
    } catch (_) {
      // A missing/expired picture must never break the card or details.
      return null;
    }
  }

  @override
  Future<CustomerDefaultAddress?> loadDefaultAddress() async {
    final response = await _apiClient.get('/api/v1/accounts/me/profile');
    final data = _dataMap(response, 'Profile response is invalid.');
    return CustomerDefaultAddress.fromProfileJson(data);
  }

  Map<String, dynamic> _dataMap(Object? response, String message) {
    if (response is! Map || response['data'] is! Map) {
      throw FormatException(message);
    }
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  void _requireId(String value, String name) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, name, 'Must not be empty.');
    }
  }
}
