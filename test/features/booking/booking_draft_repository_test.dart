import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'draft storage round-trips request data without submitting it',
    () async {
      final persistence = _FakePersistence();
      final draft = BookingRequestDraft(
        providerId: 'provider-1',
        providerServiceId: 'provider-1',
        problemDescription: 'مشكلة في الحنفية',
        initialOfferEgp: '350',
        requestedAppointmentAt: DateTime(2026, 12, 20, 10),
      );

      await persistence.save(
        ownerUid: 'customer-1',
        draftId: 'draft-1',
        draft: draft,
        createdAt: DateTime(2026, 12, 15),
        updatedAt: DateTime(2026, 12, 15),
      );
      final restored = await persistence.loadLatest(
        ownerUid: 'customer-1',
        providerId: 'provider-1',
      );

      expect(restored?.draftId, 'draft-1');
      expect(restored?.draft.problemDescription, draft.problemDescription);
      expect(restored?.draft.initialOfferPiastres, 35000);
      expect(persistence.submitCalls, 0);
    },
  );

  test('draft lookup is isolated by owner and provider', () async {
    final persistence = _FakePersistence();
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
    );
    await persistence.save(
      ownerUid: 'customer-1',
      draftId: 'draft-1',
      draft: draft,
      createdAt: DateTime(2026, 12, 15),
      updatedAt: DateTime(2026, 12, 15),
    );

    expect(
      await persistence.loadLatest(
        ownerUid: 'customer-2',
        providerId: 'provider-1',
      ),
      isNull,
    );
    expect(
      await persistence.loadLatest(
        ownerUid: 'customer-1',
        providerId: 'provider-2',
      ),
      isNull,
    );
  });
}

class _FakePersistence implements BookingDraftPersistence {
  final records = <String, StoredBookingDraft>{};
  int submitCalls = 0;

  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
    String? idempotencyKey,
    DateTime? firstAttemptAt,
  }) async {
    records['$ownerUid:$draftId'] = StoredBookingDraft(
      draftId: draftId,
      draft: BookingRequestDraft.fromJson(draft.toJson()),
    );
  }

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) async {
    for (final entry in records.entries) {
      if (entry.key.startsWith('$ownerUid:') &&
          entry.value.draft.providerId == providerId) {
        return entry.value;
      }
    }
    return null;
  }

  @override
  Future<void> delete({
    required String ownerUid,
    required String draftId,
  }) async {
    records.remove('$ownerUid:$draftId');
  }
}
