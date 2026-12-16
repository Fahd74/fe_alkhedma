import 'package:fe_alkhedma/features/notifications/domain/booking_details_route.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('builds the approved booking details location', () {
    expect(
      BookingDetailsRoute.location('booking/one'),
      '/bookings/booking%2Fone',
    );
  });

  test('rejects an empty booking id', () {
    expect(() => BookingDetailsRoute.location(' '), throwsArgumentError);
  });
}
