import 'package:flutter_test/flutter_test.dart';
import 'package:fe_alkhedma/core/storage/cache_freshness_policy.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_conflict_handler.dart';

void main() {
  group('CacheFreshnessPolicy (TTL & Freshness)', () {
    test('returns exact approved TTL durations per category', () {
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

    test('evaluates missing snapshot as missing and expired', () {
      final result = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: false,
      );

      expect(result.state, CacheFreshnessState.missing);
      expect(result.isExpired, isTrue);
      expect(result.hasSnapshot, isFalse);
    });

    test('evaluates snapshot within TTL as fresh', () {
      final fetchedAt = DateTime.utc(2026, 12, 22, 10, 0);
      final now = fetchedAt.add(const Duration(minutes: 4, seconds: 59));

      final result = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: true,
        fetchedAt: fetchedAt,
        now: now,
      );

      expect(result.state, CacheFreshnessState.fresh);
      expect(result.isExpired, isFalse);
    });

    test('evaluates snapshot at or past TTL boundary as stale', () {
      final fetchedAt = DateTime.utc(2026, 12, 22, 10, 0);
      final now = fetchedAt.add(const Duration(minutes: 5));

      final result = CacheFreshnessPolicy.evaluate(
        category: CacheDataCategory.activeBookings,
        hasSnapshot: true,
        fetchedAt: fetchedAt,
        now: now,
      );

      expect(result.state, CacheFreshnessState.stale);
      expect(result.isExpired, isTrue);
      expect(result.hasSnapshot, isTrue);
    });
  });

  group('BookingDraftConflictHandler (Versions, 409 & Retry)', () {
    const handler = BookingDraftConflictHandler();

    test('compareVersions clears changedFields when versions match', () {
      final comparison = handler.compareVersions(
        baseBookingVersion: 3,
        serverBookingVersion: 3,
        serverBookingStatus: 'pending',
        changedFields: const ['price'],
      );

      expect(comparison.hasVersionMismatch, isFalse);
      expect(comparison.changedFields, isEmpty);
    });

    test('compareVersions reports mismatch and changedFields when stale', () {
      final comparison = handler.compareVersions(
        baseBookingVersion: 2,
        serverBookingVersion: 4,
        serverBookingStatus: 'accepted',
        changedFields: const ['appointment', 'price'],
      );

      expect(comparison.hasVersionMismatch, isTrue);
      expect(comparison.changedFields, const ['appointment', 'price']);
    });

    test('handleHttp409 when action still allowed requires conflictReview without auto-retry', () {
      final outcome = handler.handleHttp409(
        draftId: 'draft-1',
        serverBookingVersion: 5,
        serverBookingStatus: 'negotiating',
        changedFields: const ['price'],
        isActionStillAllowed: true,
        idempotencyKey: 'key-123',
      );

      expect(outcome.nextState, DraftSubmissionState.conflictReview);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(outcome.idempotencyKey, 'key-123');
      expect(
        outcome.allowedActions,
        containsAll([
          DraftConflictResolutionAction.editDraft,
          DraftConflictResolutionAction.reconfirmRetry,
          DraftConflictResolutionAction.discardDraft,
        ]),
      );
    });

    test('handleHttp409 when action disallowed blocks retry and retains draft', () {
      final outcome = handler.handleHttp409(
        draftId: 'draft-2',
        serverBookingVersion: 6,
        serverBookingStatus: 'cancelled',
        isActionStillAllowed: false,
      );

      expect(outcome.nextState, DraftSubmissionState.blocked);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(
        outcome.allowedActions,
        containsAll([
          DraftConflictResolutionAction.editDraft,
          DraftConflictResolutionAction.discardDraft,
        ]),
      );
      expect(
        outcome.allowedActions,
        isNot(contains(DraftConflictResolutionAction.reconfirmRetry)),
      );
    });

    test('handleAmbiguousTimeout within 24h allows explicit reconfirmRetry with same key', () {
      final firstAttempt = DateTime.utc(2026, 12, 22, 12, 0);
      final now = firstAttempt.add(const Duration(hours: 23, minutes: 59));

      final outcome = handler.handleAmbiguousTimeout(
        draftId: 'draft-3',
        idempotencyKey: 'idem-abc',
        firstAttemptAt: firstAttempt,
        now: now,
      );

      expect(outcome.nextState, DraftSubmissionState.uncertainTimeout);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(outcome.idempotencyKey, 'idem-abc');
      expect(
        outcome.allowedActions,
        contains(DraftConflictResolutionAction.reconfirmRetry),
      );
    });

    test('handleAmbiguousTimeout outside 24h forces reconcileBeforeNewKey', () {
      final firstAttempt = DateTime.utc(2026, 12, 20, 12, 0);
      final now = firstAttempt.add(const Duration(hours: 24, seconds: 1));

      final outcome = handler.handleAmbiguousTimeout(
        draftId: 'draft-4',
        idempotencyKey: 'idem-old',
        firstAttemptAt: firstAttempt,
        now: now,
      );

      expect(outcome.nextState, DraftSubmissionState.uncertainTimeout);
      expect(outcome.retainDraft, isTrue);
      expect(outcome.allowAutomaticRetry, isFalse);
      expect(
        outcome.allowedActions,
        contains(DraftConflictResolutionAction.reconcileBeforeNewKey),
      );
      expect(
        outcome.allowedActions,
        isNot(contains(DraftConflictResolutionAction.reconfirmRetry)),
      );
    });
  });
}
