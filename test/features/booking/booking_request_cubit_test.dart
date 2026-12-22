import 'package:fe_alkhedma/core/network/api_exceptions.dart';
import 'package:fe_alkhedma/core/network/api_models.dart';
import 'package:fe_alkhedma/features/booking/application/booking_request_cubit.dart';
import 'package:fe_alkhedma/features/booking/data/booking_draft_repository.dart';
import 'package:fe_alkhedma/features/booking/data/booking_request_repository.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  
  test('saves a local draft without submitting a booking', () async {
    final remote = _FakeRemote();
    final drafts = _FakeDraftPersistence();
    final cubit = _createCubit(remote, drafts);

    await cubit.saveDraft();

    expect(drafts.saved, hasLength(1));
    expect(remote.calls, 0);
    expect(cubit.state.result, isNull);
    await cubit.close();
  });

  test('blocks invalid submit and exposes field errors', () async {
    final cubit = _createCubit(_FakeRemote(), _FakeDraftPersistence());

    expect(await cubit.submit(), isFalse);
    expect(cubit.state.validationErrors['problemDescription'], isNotNull);
    expect(cubit.state.validationErrors['initialOffer'], isNotNull);
    await cubit.close();
  });

  test('retains the same idempotency key across explicit retry', () async {
    final remote = _FakeRemote()..failFirst = true;
    final cubit = _createCubit(remote, _FakeDraftPersistence());
    cubit.updateDraft(_validDraft());

    expect(await cubit.submit(), isFalse);
    expect(await cubit.submit(), isTrue);
    expect(remote.idempotencyKeys, hasLength(2));
    expect(remote.idempotencyKeys.first, remote.idempotencyKeys.last);
    await cubit.close();
  });

  test(
    'generates a new idempotency key after a successful submission',
    () async {
      final remote = _FakeRemote();
      final drafts = _FakeDraftPersistence();
      final cubit = _createCubit(remote, drafts);
      cubit.updateDraft(_validDraft());

      expect(await cubit.submit(), isTrue);
      cubit.updateDraft(
        _validDraft().copyWith(problemDescription: 'مشكلة جديدة'),
      );
      expect(await cubit.submit(), isTrue);
      expect(remote.idempotencyKeys, hasLength(2));
      expect(remote.idempotencyKeys.first, isNot(remote.idempotencyKeys.last));
      expect(drafts.deleteCalls, 2);
      await cubit.close();
    },
  );

  test('restores the latest persisted draft without submitting', () async {
    final drafts = _FakeDraftPersistence()
      ..stored = StoredBookingDraft(
        draftId: 'draft-1',
        draft: _validDraft().copyWith(problemDescription: 'مسودة محفوظة'),
      );
    final cubit = _createCubit(_FakeRemote(), drafts);

    final restored = await cubit.restoreDraft();

    expect(restored?.draftId, 'draft-1');
    expect(cubit.state.draft.problemDescription, 'مسودة محفوظة');
    expect(drafts.loadCalls, 1);
    await cubit.close();
  });

  test('maps server field errors to the form', () async {
    final remote = _FakeRemote()..fieldError = true;
    final cubit = _createCubit(remote, _FakeDraftPersistence());
    cubit.updateDraft(_validDraft());

    expect(await cubit.submit(), isFalse);
    expect(
      cubit.state.validationErrors['problemDescription'],
      'الوصف غير صالح',
    );
    await cubit.close();
  });

  test('rotates idempotency key when draft is edited after failure', () async {
    final remote = _FakeRemote()..failFirst = true;
    final cubit = _createCubit(remote, _FakeDraftPersistence());
    cubit.updateDraft(_validDraft());

    expect(await cubit.submit(), isFalse);
    cubit.updateDraft(_validDraft().copyWith(problemDescription: 'وصف معدل'));
    expect(await cubit.submit(), isTrue);

    expect(remote.idempotencyKeys, hasLength(2));
    expect(remote.idempotencyKeys.first, isNot(remote.idempotencyKeys.last));
    await cubit.close();
  });

  test('joins multiple field errors with Arabic comma and uses valid Arabic fallback', () async {
    final remote = _FakeRemote()
      ..customError = const ApiException(
        message: 'تحقق',
        statusCode: 422,
        code: 'VALIDATION_ERROR',
        fieldErrors: {
          'problemDescription': ['مطلوب', 'قصير'],
        },
      );
    final cubit = _createCubit(remote, _FakeDraftPersistence());
    cubit.updateDraft(_validDraft());

    expect(await cubit.submit(), isFalse);
    expect(cubit.state.validationErrors['problemDescription'], 'مطلوب، قصير');

    remote.customError = StateError('unexpected');
    expect(await cubit.submit(), isFalse);
    expect(cubit.state.errorMessage, isNot(contains('?')));
    expect(cubit.state.errorMessage, 'تعذر تنفيذ الطلب الآن. حاول مرة أخرى.');
    await cubit.close();
  });
}

BookingRequestCubit _createCubit(
  _FakeRemote remote,
  _FakeDraftPersistence drafts,
) => BookingRequestCubit(
  initialDraft: const BookingRequestDraft(
    providerId: 'provider-1',
    providerServiceId: 'provider-1',
  ),
  repository: BookingRequestRepository(remote),
  draftPersistence: drafts,
  ownerUid: 'customer-1',
  now: () => DateTime(2026, 12, 15, 10),
);

BookingRequestDraft _validDraft() => BookingRequestDraft(
  providerId: 'provider-1',
  providerServiceId: 'provider-1',
  problemDescription: 'مشكلة في الحنفية',
  initialOfferEgp: '300',
  requestedAppointmentAt: DateTime(2026, 12, 20, 9),
);

class _FakeRemote implements BookingRequestRemoteDataSource {
  bool failFirst = false;
  bool fieldError = false;
  Object? customError;
  int calls = 0;
  final idempotencyKeys = <String>[];

  @override
  Future<Map<String, dynamic>> create(
    Map<String, dynamic> body, {
    required RequestOptions options,
  }) async {
    calls++;
    idempotencyKeys.add(options.idempotencyKey!);
    if (customError != null) {
      throw customError!;
    }
    if (fieldError) {
      throw const ApiException(
        message: 'البيانات المدخلة غير صحيحة',
        statusCode: 422,
        fieldErrors: {'problemDescription': 'الوصف غير صالح'},
      );
    }
    if (failFirst) {
      failFirst = false;
      throw StateError('temporary failure');
    }
    return const {'bookingId': 'booking-1', 'status': 'pending', 'version': 1};
  }
}

class _FakeDraftPersistence implements BookingDraftPersistence {
  final saved = <BookingRequestDraft>[];
  StoredBookingDraft? stored;
  int loadCalls = 0;
  int deleteCalls = 0;

  @override
  Future<void> save({
    required String ownerUid,
    required String draftId,
    required BookingRequestDraft draft,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) async {
    saved.add(draft);
  }

  @override
  Future<StoredBookingDraft?> loadLatest({
    required String ownerUid,
    required String providerId,
  }) async {
    loadCalls++;
    return stored;
  }

  @override
  Future<void> delete({
    required String ownerUid,
    required String draftId,
  }) async {
    deleteCalls++;
  }
}
