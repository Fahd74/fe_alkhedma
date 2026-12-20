import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/storage/encrypted_storage_service.dart';
import '../../reviews/domain/review_models.dart';
import '../domain/discovery_models.dart';

/// Snapshot persistence for discovery cache, on the existing encrypted
/// Drift tables (no schema expansion): search first page = ordered provider
/// ids + provider summaries, details = JSON fields, reviews = review rows.
/// Known limits of the existing schema: the next cursor is not stored
/// (offline pagination resume is out of scope) and cached reviews do not
/// retain the customer display name or reply creation timestamp (the review
/// timestamp is used as a fallback and is not shown in the UI).
abstract interface class DiscoveryCacheStore {
  Future<List<ProviderCardData>?> readSearchPage({
    required String ownerUid,
    required String queryKey,
  });

  Future<void> writeSearchPage({
    required String ownerUid,
    required String queryKey,
    required String governorateId,
    required List<ProviderCardData> items,
    required DateTime fetchedAt,
  });

  Future<ProviderDetailsData?> readDetails({
    required String ownerUid,
    required String providerId,
  });

  Future<void> writeDetails({
    required String ownerUid,
    required ProviderDetailsData details,
    required DateTime fetchedAt,
  });

  Future<List<Review>?> readReviews({
    required String ownerUid,
    required String providerId,
  });

  Future<void> writeReviews({
    required String ownerUid,
    required String providerId,
    required List<Review> reviews,
    required DateTime fetchedAt,
  });
}

class EncryptedDiscoveryCacheStore implements DiscoveryCacheStore {
  EncryptedDiscoveryCacheStore(this._storage);

  final Future<EncryptedStorageService> _storage;

  Future<AppDatabase> get _database async => (await _storage).database;

  @override
  Future<List<ProviderCardData>?> readSearchPage({
    required String ownerUid,
    required String queryKey,
  }) async {
    final database = await _database;
    final page =
        await (database.select(database.cachedSearchPageEntries)..where(
              (row) =>
                  row.ownerUid.equals(ownerUid) &
                  row.queryKey.equals(queryKey) &
                  row.pageCursor.equals(''),
            ))
            .getSingleOrNull();
    if (page == null) return null;
    final ids = (jsonDecode(page.orderedProviderIdsJson) as List)
        .whereType<String>()
        .toList();
    if (ids.isEmpty) return const [];
    final summaries =
        await (database.select(database.cachedProviderSummaryEntries)..where(
              (row) => row.ownerUid.equals(ownerUid) & row.providerId.isIn(ids),
            ))
            .get();
    final byId = {for (final row in summaries) row.providerId: row};
    final items = <ProviderCardData>[];
    for (final id in ids) {
      final row = byId[id];
      if (row == null) continue;
      items.add(
        ProviderCardData(
          providerId: row.providerId,
          providerName: row.displayName,
          profilePictureMediaAssetId: row.photoRef,
          serviceCategoryId: row.categoryId,
          // Arabic display name is resolved from the local catalogue by id.
          serviceCategoryName: '',
          startingPricePiastres: row.startingPricePiastres,
          averageRating: row.rating,
          reviewCount: row.reviewCount,
          hasReviews: row.reviewCount > 0,
        ),
      );
    }
    return items;
  }

  @override
  Future<void> writeSearchPage({
    required String ownerUid,
    required String queryKey,
    required String governorateId,
    required List<ProviderCardData> items,
    required DateTime fetchedAt,
  }) async {
    final storage = await _storage;
    final database = storage.database;
    for (final item in items) {
      await database
          .into(database.cachedProviderSummaryEntries)
          .insertOnConflictUpdate(
            CachedProviderSummaryEntriesCompanion.insert(
              ownerUid: ownerUid,
              providerId: item.providerId,
              displayName: item.providerName,
              photoRef: Value(item.profilePictureMediaAssetId),
              categoryId: item.serviceCategoryId,
              governorateId: governorateId,
              startingPricePiastres: item.startingPricePiastres,
              rating: Value(item.averageRating),
              reviewCount: Value(item.reviewCount),
              serverUpdatedAt: fetchedAt.toUtc(),
            ),
          );
    }
    await storage.upsertSearchPage(
      ownerUid: ownerUid,
      queryKey: queryKey,
      orderedProviderIds: items.map((item) => item.providerId).toList(),
      fetchedAt: fetchedAt,
    );
  }

  @override
  Future<ProviderDetailsData?> readDetails({
    required String ownerUid,
    required String providerId,
  }) async {
    final database = await _database;
    final row =
        await (database.select(database.cachedProviderDetailEntries)..where(
              (entry) =>
                  entry.ownerUid.equals(ownerUid) &
                  entry.providerId.equals(providerId),
            ))
            .getSingleOrNull();
    if (row == null) return null;
    final decoded = jsonDecode(row.profileFieldsJson);
    if (decoded is! Map) return null;
    return ProviderDetailsData.fromJson(Map<String, dynamic>.from(decoded));
  }

  @override
  Future<void> writeDetails({
    required String ownerUid,
    required ProviderDetailsData details,
    required DateTime fetchedAt,
  }) async {
    final database = await _database;
    final json = details.toJson();
    await database
        .into(database.cachedProviderDetailEntries)
        .insertOnConflictUpdate(
          CachedProviderDetailEntriesCompanion.insert(
            ownerUid: ownerUid,
            providerId: details.providerId,
            profileFieldsJson: jsonEncode(json),
            serviceSnapshotJson: jsonEncode(json['service']),
            coverageSummaryJson: jsonEncode(json['governorates']),
            scheduleSummaryJson: jsonEncode(json['workingDays']),
            serverUpdatedAt: fetchedAt.toUtc(),
          ),
        );
  }

  @override
  Future<List<Review>?> readReviews({
    required String ownerUid,
    required String providerId,
  }) async {
    final database = await _database;
    final rows =
        await (database.select(database.cachedProviderReviewEntries)
              ..where(
                (row) =>
                    row.ownerUid.equals(ownerUid) &
                    row.providerId.equals(providerId),
              )
              ..orderBy([(row) => OrderingTerm.desc(row.serverUpdatedAt)]))
            .get();
    if (rows.isEmpty) {
      // Distinguish a cached empty review list from a cache miss without
      // expanding the Drift schema by checking cache_metadata.
      final metadata = await (await _storage).getCacheMetadata(
        ownerUid: ownerUid,
        cacheKey: 'discovery:reviews:$providerId',
      );
      return metadata == null ? null : const [];
    }
    return rows
        .map(
          (row) => Review(
            reviewId: row.reviewId,
            bookingId: '',
            providerId: row.providerId,
            // Existing schema does not retain the customer display name.
            customerDisplayName: 'عميل',
            rating: row.rating.round(),
            comment: row.comment.isEmpty ? null : row.comment,
            createdAt: row.serverUpdatedAt,
            reply: row.reply == null
                ? null
                : ProviderReply(
                    text: row.reply!,
                    createdAt: row.serverUpdatedAt,
                  ),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> writeReviews({
    required String ownerUid,
    required String providerId,
    required List<Review> reviews,
    required DateTime fetchedAt,
  }) async {
    final database = await _database;
    await (database.delete(database.cachedProviderReviewEntries)..where(
          (row) =>
              row.ownerUid.equals(ownerUid) & row.providerId.equals(providerId),
        ))
        .go();
    for (final review in reviews) {
      await database
          .into(database.cachedProviderReviewEntries)
          .insertOnConflictUpdate(
            CachedProviderReviewEntriesCompanion.insert(
              ownerUid: ownerUid,
              reviewId: review.reviewId,
              providerId: providerId,
              rating: review.rating.toDouble(),
              comment: review.comment ?? '',
              reply: Value(review.reply?.text),
              serverUpdatedAt: review.createdAt.toUtc(),
            ),
          );
    }
  }
}
