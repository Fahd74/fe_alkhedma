enum CacheDataCategory {
  discoverySearch,
  providerDetails,
  providerReviews,
  activeBookings,
  closedBookingHistory,
  accountProfile,
  drafts,
  draftMedia,
}

enum CacheFreshnessState { missing, fresh, stale }

class CacheFreshnessEvaluation {
  const CacheFreshnessEvaluation({
    required this.state,
    required this.isExpired,
    required this.hasSnapshot,
    required this.ttl,
    this.fetchedAt,
    this.expiresAt,
  });

  final CacheFreshnessState state;
  final bool isExpired;
  final bool hasSnapshot;
  final Duration? ttl;
  final DateTime? fetchedAt;
  final DateTime? expiresAt;
}

class CacheFreshnessPolicy {
  const CacheFreshnessPolicy._();

  static Duration? ttlFor(CacheDataCategory category) {
    switch (category) {
      case CacheDataCategory.discoverySearch:
        return const Duration(minutes: 15);
      case CacheDataCategory.providerDetails:
      case CacheDataCategory.providerReviews:
      case CacheDataCategory.accountProfile:
        return const Duration(minutes: 30);
      case CacheDataCategory.activeBookings:
        return const Duration(minutes: 5);
      case CacheDataCategory.closedBookingHistory:
        return const Duration(hours: 24);
      case CacheDataCategory.drafts:
      case CacheDataCategory.draftMedia:
        return null;
    }
  }

  static DateTime? computeExpiresAt({
    required CacheDataCategory category,
    required DateTime fetchedAt,
  }) {
    final ttl = ttlFor(category);
    if (ttl == null) return null;
    return fetchedAt.toUtc().add(ttl);
  }

  static CacheFreshnessEvaluation evaluate({
    required CacheDataCategory category,
    required bool hasSnapshot,
    DateTime? fetchedAt,
    DateTime? expiresAt,
    DateTime? now,
  }) {
    final ttl = ttlFor(category);
    final effectiveNow = (now ?? DateTime.now()).toUtc();
    final utcFetchedAt = fetchedAt?.toUtc();
    final effectiveExpiresAt =
        expiresAt?.toUtc() ??
        (utcFetchedAt != null && ttl != null ? utcFetchedAt.add(ttl) : null);

    if (!hasSnapshot) {
      return CacheFreshnessEvaluation(
        state: CacheFreshnessState.missing,
        isExpired: true,
        hasSnapshot: false,
        ttl: ttl,
        fetchedAt: utcFetchedAt,
        expiresAt: effectiveExpiresAt,
      );
    }

    if (utcFetchedAt == null) {
      return CacheFreshnessEvaluation(
        state: CacheFreshnessState.stale,
        isExpired: true,
        hasSnapshot: true,
        ttl: ttl,
        expiresAt: effectiveExpiresAt,
      );
    }

    final expired =
        effectiveExpiresAt != null && !effectiveExpiresAt.isAfter(effectiveNow);

    return CacheFreshnessEvaluation(
      state: expired ? CacheFreshnessState.stale : CacheFreshnessState.fresh,
      isExpired: expired,
      hasSnapshot: true,
      ttl: ttl,
      fetchedAt: utcFetchedAt,
      expiresAt: effectiveExpiresAt,
    );
  }
}
