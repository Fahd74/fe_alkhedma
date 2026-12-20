import '../../reviews/domain/review_models.dart';
import 'discovery_models.dart';

class DiscoveryReviewsPage {
  const DiscoveryReviewsPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
    this.isStale = false,
    this.lastSyncedAt,
    this.refreshError,
  });

  final List<Review> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isStale;
  final DateTime? lastSyncedAt;
  final Object? refreshError;
}

/// Read-only discovery access. First pages/details may be served from the
/// account-scoped cache with honest stale marking; later pages always come
/// from the network because offline pagination resume is out of scope.
abstract interface class DiscoveryRepository {
  Future<DiscoverySearchPage> searchProviders({
    required String governorateId,
    String? serviceCategoryId,
    String? name,
    DiscoverySort sortBy = DiscoverySort.rating,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  });

  Future<ProviderDetailsResult> getProviderDetails(
    String providerId, {
    bool forceRefresh = false,
  });

  Future<DiscoveryReviewsPage> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  });

  /// Signed download URL for a profile picture, or null when unavailable.
  /// The URL expires (600s) and must never be persisted.
  Future<Uri?> resolveProfilePictureUrl(String? mediaAssetId);

  /// Default address of the signed-in customer, for governorate preselection
  /// and booking handoff. Null when the profile has none.
  Future<CustomerDefaultAddress?> loadDefaultAddress();
}
