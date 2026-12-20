/// Backend-approved booking notification event types (SRS FR-NOTIF-002/003,
/// mirrored from `backend/.../modules/notifications/events.py`).
///
/// This is an allowlist, not a denylist: chat events
/// (`chatMessage`/`chatMessageSent`, FR-NOTIF-004), unknown event types and
/// differently-cased variants never produce a foreground banner or a tap
/// route. Adding a backend event type requires adding it here in the same
/// change, otherwise the Flutter side deliberately ignores it.
const approvedBookingNotificationEventTypes = <String>{
  'bookingRequested',
  'offerSubmitted',
  'offerResponded',
  'clarificationRequested',
  'clarificationResponded',
  'appointmentProposed',
  'appointmentResponded',
  'bookingAccepted',
  'bookingRejected',
  'bookingCancelled',
  'bookingExecutionStatusChanged',
};

class BookingNotificationTapIntent {
  const BookingNotificationTapIntent({
    required this.eventType,
    required this.bookingId,
    required this.notificationId,
  });

  final String eventType;
  final String bookingId;
  final String notificationId;

  /// Parses only the allowlisted routing keys (`eventType`, `bookingId`,
  /// `notificationId`). Any other data key is stripped, never routed or
  /// displayed, and a non-allowlisted [eventType] rejects the whole payload.
  static BookingNotificationTapIntent? tryParse(Map<String, dynamic> data) {
    final eventType = data['eventType'];
    if (eventType is! String ||
        !approvedBookingNotificationEventTypes.contains(eventType)) {
      return null;
    }
    final bookingId = _requiredString(data['bookingId']);
    final notificationId = _requiredString(data['notificationId']);
    if (bookingId == null || notificationId == null) {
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
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
