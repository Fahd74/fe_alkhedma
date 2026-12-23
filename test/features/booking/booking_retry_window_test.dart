import 'package:flutter_test/flutter_test.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_conflict_handler.dart';

void main() {
  final first = DateTime.utc(2026, 12, 20, 12);
  const handler = BookingDraftConflictHandler();
  for (final age in <Duration>[
    const Duration(hours: 24),
    const Duration(seconds: -1),
  ]) {
    test('expired or reversed clock must reconcile ($age)', () {
      final outcome = handler.handleAmbiguousTimeout(
        draftId: 'test',
        idempotencyKey: 'key',
        firstAttemptAt: first,
        now: first.add(age),
      );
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
  }
}
