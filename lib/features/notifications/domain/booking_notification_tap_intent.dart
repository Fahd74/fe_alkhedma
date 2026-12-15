class BookingNotificationTapIntent {
  const BookingNotificationTapIntent({
    required this.eventType,
    required this.bookingId,
    required this.notificationId,
  });

  final String eventType;
  final String bookingId;
  final String notificationId;

  static BookingNotificationTapIntent? tryParse(Map<String, dynamic> data) {
    final eventType = _requiredString(data['eventType']);
    final bookingId = _requiredString(data['bookingId']);
    final notificationId = _requiredString(data['notificationId']);
    if (eventType == null || bookingId == null || notificationId == null) {
      return null;
    }
    return BookingNotificationTapIntent(
      eventType: eventType,
      bookingId: bookingId,
      notificationId: notificationId,
    );
  }

  Map<String, String> toRouteArguments() => {
    'eventType': eventType,
    'bookingId': bookingId,
    'notificationId': notificationId,
  };

  static String? _requiredString(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value;
  }
}
