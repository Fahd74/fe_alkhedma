import 'package:fe_alkhedma/features/booking/domain/booking_request.dart';
import 'package:fe_alkhedma/features/booking/domain/booking_request_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validator = BookingRequestValidator();
  final now = DateTime(2026, 12, 15, 10);

  test('accepts a valid request and serializes integer piastres', () {
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      problemDescription: 'إصلاح تسريب في المطبخ',
      initialOfferEgp: '300.50',
      requestedAppointmentAt: DateTime(2026, 12, 16, 9),
      mediaAssetIds: const ['media-1'],
    );

    expect(validator.validate(draft, now: () => now), isEmpty);
    expect(draft.toJson()['initialOffer'], {'amountPiastres': 30050});
    expect(draft.toJson()['mediaAssetIds'], ['media-1']);
  });

  test('requires description, offer, appointment and matching provider service', () {
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'service-2',
    );

    final errors = validator.validate(draft, now: () => now);

    expect(errors.keys, containsAll([
      'providerServiceId',
      'problemDescription',
      'initialOffer',
      'requestedAppointmentAt',
    ]));
  });

  test('enforces one image and the minimum offer', () {
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      problemDescription: 'مشكلة',
      initialOfferEgp: '299.99',
      requestedAppointmentAt: DateTime(2026, 12, 16, 9),
      mediaAssetIds: const ['media-1', 'media-2'],
    );

    final errors = validator.validate(draft, now: () => now);

    expect(errors['initialOffer'], isNotNull);
    expect(errors['mediaAssetIds'], isNotNull);
  });

  test('rejects past and sub-minute appointments', () {
    final base = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      problemDescription: 'مشكلة',
      initialOfferEgp: '300',
    );

    expect(
      validator.validate(
        base.copyWith(requestedAppointmentAt: DateTime(2026, 12, 15, 9)),
        now: () => now,
      )['requestedAppointmentAt'],
      isNotNull,
    );
    expect(
      validator.validate(
        base.copyWith(
          requestedAppointmentAt: DateTime(2026, 12, 16, 9, 0, 1),
        ),
        now: () => now,
      )['requestedAppointmentAt'],
      isNotNull,
    );
  });

  test('validates an explicitly supplied service address', () {
    final draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      problemDescription: 'مشكلة',
      initialOfferEgp: '300',
      requestedAppointmentAt: DateTime(2026, 12, 16, 9),
      serviceAddress: const BookingAddress(
        governorateId: '',
        cityArea: 'مدينة نصر',
        street: 'شارع ١',
        buildingNumber: '١٠',
      ),
    );

    expect(
      validator.validate(draft, now: () => now),
      containsPair('serviceAddress.governorateId', 'هذا الحقل مطلوب.'),
    );
  });

  test('can clear an optional service address from a draft', () {
    const draft = BookingRequestDraft(
      providerId: 'provider-1',
      providerServiceId: 'provider-1',
      serviceAddress: BookingAddress(
        governorateId: 'giza',
        cityArea: 'الهرم',
        street: 'شارع ١',
        buildingNumber: '١٠',
      ),
    );

    expect(draft.copyWith(clearServiceAddress: true).serviceAddress, isNull);
  });
}
