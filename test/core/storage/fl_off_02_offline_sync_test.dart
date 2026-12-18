import 'package:fe_alkhedma/core/storage/cache_freshness_policy.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_conflict_handler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CacheFreshnessPolicy TTLs', () {
    test('returns approved TTLs per category', () {
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.discoverySearch),
        const Duration(minutes: 15),
      );
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.providerDetails),
        const Duration(minutes: 30),
      );
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.providerReviews),
        const Duration(minutes: 30),
      );
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.accountProfile),
        const Duration(minutes: 30),
      );
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.activeBookings),
        const Duration(minutes: 5),
      );
      expect(
        CacheFreshnessPolicy.ttlFor(CacheDataCategory.closedBookingHistory),
        const Duration(hours: 24),
      );
      expect(CacheFreshnessPolicy.ttlFor(CacheDataCategory.drafts), isNull);
      expect(CacheFreshnessPolicy.ttlFor(CacheDataCategory.draftMedia), isNull);
    });

    test('marks expired snapshot as stale instead of missing', () {
      final fetchedAt = DateTime.utc(2026, 12, 18, 10, 0);
      final expiresAt = CacheFreshnessPolicy.computeExpiresAt(
        category: CacheDataCategory.activeBookings,
        fetchedAt: fetchedAt,
      );

      final beforeExpiry = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: true,
        fetchedAt: fetchedAt,
        expiresAt: expiresAt,
        now: DateTime.utc(2026, 12, 18, 10, 4, 59),
      );
      expect(beforeExpiry.state, CacheFreshnessState.fresh);

      final afterExpiry = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: true,
        fetchedAt: fetchedAt,
        expiresAt: expiresAt,
        now: DateTime.utc(2026, 12, 18, 10, 5),
      );
      expect(afterExpiry.state, CacheFreshnessState.stale);
      expect(afterExpiry.hasSnapshot, isTrue);
    });
  });

  group('BookingDraftConflictHandler', () {
    const handler = BookingDraftConflictHandler();

    test('detects version mismatch on booking comparison', () {
      final comparison = handler.compareVersions(
        baseBookingVersion: 2,
        serverBookingVersion: 3,
        serverBookingStatus: 'Negotiating',
        changedFields: const ['priceOffer', 'version'],
      );

      expect(comparison.hasVersionMismatch, isTrue);
      expect(comparison.changedFields, ['priceOffer', 'version']);
    });

    test('retains draft and requires review on 409 when action allowed', () {
      final outcome = handler.handleHttp409(
        draftId: 'draft-1',
        serverBookingVersion: 4,
        serverBookingStatus: 'PendingOffer',
        changedFields: const ['version'],
        isActionStillAllowed: true,
        idempotencyKey: 'idem-1',
      );

      expect(outcome.nextState, DraftSubmissionState.conflictReview);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(
        outcome.allowedActions,
        contains(DraftConflictResolutionAction.reconfirmRetry),
      );
    });

    test('blocks draft when 409 invalidates action', () {
      final outcome = handler.handleHttp409(
        draftId: 'draft-2',
        serverBookingVersion: 5,
        serverBookingStatus: 'Cancelled',
        isActionStillAllowed: false,
      );

      expect(outcome.nextState, DraftSubmissionState.blocked);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(
        outcome.allowedActions,
        isNot(contains(DraftConflictResolutionAction.reconfirmRetry)),
      );
    });

    test('handles ambiguous timeout inside and outside 24h window', () {
      final firstAttempt = DateTime.utc(2026, 12, 18, 0, 0);

      final insideWindow = handler.handleAmbiguousTimeout(
        draftId: 'draft-3',
        idempotencyKey: 'idem-3',
        firstAttemptAt: firstAttempt,
        now: DateTime.utc(2026, 12, 18, 12, 0),
      );
      expect(insideWindow.nextState, DraftSubmissionState.uncertainTimeout);
      expect(insideWindow.retainDraft, isTrue);
      expect(insideWindow.allowAutomaticRetry, isFalse);
      expect(
        insideWindow.allowedActions,
        contains(DraftConflictResolutionAction.reconfirmRetry),
      );

      final outsideWindow = handler.handleAmbiguousTimeout(
        draftId: 'draft-3',
        idempotencyKey: 'idem-3',
        firstAttemptAt: firstAttempt,
        now: DateTime.utc(2026, 12, 19, 1, 0),
      );
      expect(
        outsideWindow.allowedActions,
        contains(DraftConflictResolutionAction.reconcileBeforeNewKey),
      );
    });
  });
}
