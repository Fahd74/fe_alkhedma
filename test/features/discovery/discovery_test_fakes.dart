import 'package:fe_alkhedma/core/config/reference_catalogue.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_models.dart';
import 'package:fe_alkhedma/features/discovery/domain/discovery_repository.dart';
import 'package:fe_alkhedma/features/reviews/domain/review_models.dart';

ReferenceCatalogue testCatalogue() => const ReferenceCatalogue(
  version: 1,
  serviceCategories: [
    ReferenceItem(id: 'cat-plumbing', name: 'Plumbing', nameAr: 'سباكة'),
    ReferenceItem(id: 'cat-electrical', name: 'Electrical', nameAr: 'كهرباء'),
  ],
  governorates: [
    ReferenceItem(id: 'gov-cairo', name: 'Cairo', nameAr: 'القاهرة'),
    ReferenceItem(
      id: 'gov-alexandria',
      name: 'Alexandria',
      nameAr: 'الإسكندرية',
    ),
  ],
);

ProviderCardData testCard({
  String id = 'provider-1',
  String name = 'أحمد محمد',
  String categoryId = 'cat-plumbing',
  int price = 15000,
  double? rating = 4.8,
  int reviewCount = 32,
  String? photoId,
}) => ProviderCardData(
  providerId: id,
  providerName: name,
  profilePictureMediaAssetId: photoId,
  serviceCategoryId: categoryId,
  serviceCategoryName: 'Plumbing',
  startingPricePiastres: price,
  averageRating: rating,
  reviewCount: reviewCount,
  hasReviews: reviewCount > 0,
);

ProviderDetailsData testDetails({String id = 'provider-1'}) =>
    ProviderDetailsData(
      providerId: id,
      providerName: 'أحمد محمد',
      bio: 'فني سباكة وتركيبات منزلية.',
      yearsOfExperience: 8,
      serviceCategoryId: 'cat-plumbing',
      startingPricePiastres: 15000,
      governorates: const [
        ProviderGovernorate(id: 'gov-cairo', name: 'Cairo'),
        ProviderGovernorate(id: 'gov-giza', name: 'Giza'),
      ],
      workingDays: const [
        WorkingDay(
          weekday: 1,
          periods: [WorkingPeriod(startTime: '09:00', endTime: '17:00')],
        ),
      ],
      averageRating: 4.8,
      reviewCount: 32,
      hasReviews: true,
    );

Review testReview({String id = 'review-1', bool withReply = true}) => Review(
  reviewId: id,
  bookingId: 'booking-1',
  providerId: 'provider-1',
  customerDisplayName: 'منى حسن',
  rating: 5,
  comment: 'عمل شغل نظيف وسريع.',
  createdAt: DateTime.utc(2026, 12, 10),
  reply: withReply
      ? ProviderReply(
          text: 'شكرًا لثقتك.',
          createdAt: DateTime.utc(2026, 12, 11),
        )
      : null,
);

class FakeDiscoveryRepository implements DiscoveryRepository {
  FakeDiscoveryRepository({
    this.searchPages = const [],
    this.details,
    this.reviewsPages = const [],
    this.defaultAddress,
    this.searchError,
    this.detailsError,
    this.reviewsError,
    this.pictureUrl,
    this.onResolvePicture,
    this.onLoadDefaultAddress,
    this.onSearch,
    this.onGetDetails,
    this.onListReviews,
  });

  final List<DiscoverySearchPage> searchPages;
  final ProviderDetailsData? details;
  final List<DiscoveryReviewsPage> reviewsPages;
  final CustomerDefaultAddress? defaultAddress;
  final Object? searchError;
  final Object? detailsError;
  final Object? reviewsError;
  final Uri? pictureUrl;
  final Future<Uri?> Function(String? mediaAssetId)? onResolvePicture;
  final Future<CustomerDefaultAddress?> Function()? onLoadDefaultAddress;
  final Future<DiscoverySearchPage> Function({
    required String governorateId,
    String? serviceCategoryId,
    String? name,
    required DiscoverySort sortBy,
    String? cursor,
    required int limit,
    required bool forceRefresh,
  })?
  onSearch;
  final Future<ProviderDetailsResult> Function(
    String providerId, {
    required bool forceRefresh,
  })?
  onGetDetails;
  final Future<DiscoveryReviewsPage> Function({
    required String providerId,
    String? cursor,
    required int limit,
    required bool forceRefresh,
  })?
  onListReviews;

  final List<
    ({
      String governorateId,
      String? categoryId,
      String? name,
      DiscoverySort sortBy,
      String? cursor,
    })
  >
  searchCalls = [];
  final List<bool> searchForceRefreshCalls = [];
  final List<bool> detailsForceRefreshCalls = [];
  int reviewsCallCount = 0;
  int pictureCallCount = 0;
  int _searchIndex = 0;
  int _reviewsIndex = 0;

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
    searchCalls.add((
      governorateId: governorateId,
      categoryId: serviceCategoryId,
      name: name,
      sortBy: sortBy,
      cursor: cursor,
    ));
    searchForceRefreshCalls.add(forceRefresh);
    if (onSearch != null) {
      return onSearch!(
        governorateId: governorateId,
        serviceCategoryId: serviceCategoryId,
        name: name,
        sortBy: sortBy,
        cursor: cursor,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    if (searchError != null) throw searchError!;
    if (searchPages.isEmpty) {
      return const DiscoverySearchPage(items: [], hasMore: false);
    }
    final page = searchPages[_searchIndex.clamp(0, searchPages.length - 1)];
    _searchIndex++;
    return page;
  }

  @override
  Future<ProviderDetailsResult> getProviderDetails(
    String providerId, {
    bool forceRefresh = false,
  }) async {
    detailsForceRefreshCalls.add(forceRefresh);
    if (onGetDetails != null) {
      return onGetDetails!(providerId, forceRefresh: forceRefresh);
    }
    if (detailsError != null) throw detailsError!;
    return ProviderDetailsResult(
      details: details ?? testDetails(id: providerId),
    );
  }

  @override
  Future<DiscoveryReviewsPage> listProviderReviews({
    required String providerId,
    String? cursor,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    reviewsCallCount++;
    if (onListReviews != null) {
      return onListReviews!(
        providerId: providerId,
        cursor: cursor,
        limit: limit,
        forceRefresh: forceRefresh,
      );
    }
    if (reviewsError != null) throw reviewsError!;
    if (reviewsPages.isEmpty) {
      return const DiscoveryReviewsPage(items: [], hasMore: false);
    }
    final page = reviewsPages[_reviewsIndex.clamp(0, reviewsPages.length - 1)];
    _reviewsIndex++;
    return page;
  }

  @override
  Future<Uri?> resolveProfilePictureUrl(String? mediaAssetId) async {
    if (mediaAssetId != null) pictureCallCount++;
    if (onResolvePicture != null) return onResolvePicture!(mediaAssetId);
    return mediaAssetId == null ? null : pictureUrl;
  }

  @override
  Future<CustomerDefaultAddress?> loadDefaultAddress() async {
    if (onLoadDefaultAddress != null) return onLoadDefaultAddress!();
    return defaultAddress;
  }
}
