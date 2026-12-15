import 'package:flutter_test/flutter_test.dart';
import '../../../lib/features/bookings/domain/booking_models.dart';

void main() {
  test('CreateBookingDraft validates minimum price and 1000-char limit', () {
    final slot = DateTime(2026, 12, 20, 14, 0);

    final invalidDraft = CreateBookingDraft(
      providerId: 'p1',
      providerServiceId: 's1',
      serviceTitle: 'سباكة',
      problemDescription: 'تسريب مياه',
      startingPricePiastres: 5000,
      initialOfferPiastres: 1000,
      requestedAppointmentAt: slot,
    );
    expect(invalidDraft.validate(), isNotNull);

    final validDraft = CreateBookingDraft(
      providerId: 'p1',
      providerServiceId: 's1',
      serviceTitle: 'سباكة',
      problemDescription: 'تسريب مياه',
      startingPricePiastres: 5000,
      initialOfferPiastres: 10000,
      requestedAppointmentAt: slot,
    );
    expect(validDraft.validate(), isNull);

    final tooLongDraft = CreateBookingDraft(
      providerId: 'p1',
      providerServiceId: 's1',
      serviceTitle: 'سباكة',
      problemDescription: 'أ' * 1001,
      startingPricePiastres: 5000,
      initialOfferPiastres: 10000,
      requestedAppointmentAt: slot,
    );
    expect(tooLongDraft.validate(), isNotNull);
  });
}