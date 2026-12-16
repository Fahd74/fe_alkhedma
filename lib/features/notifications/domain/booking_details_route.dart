class BookingDetailsRoute {
  const BookingDetailsRoute._();

  static const name = 'booking-details';
  static const pattern = '/bookings/:bookingId';

  static String location(String bookingId) {
    final value = bookingId.trim();
    if (value.isEmpty) throw ArgumentError.value(bookingId, 'bookingId');
    return '/bookings/${Uri.encodeComponent(value)}';
  }
}
