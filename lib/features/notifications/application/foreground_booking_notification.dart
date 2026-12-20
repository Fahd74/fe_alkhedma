import 'package:flutter/material.dart';

import '../domain/booking_notification_tap_intent.dart';

/// Generic foreground text. The server notification body is deliberately not
/// displayed: the approved payload (decision D-01) carries no private booking
/// details, and echoing an arbitrary body would reopen that leak if a future
/// sender added details to it.
const foregroundBookingNotificationText = 'لديك تحديث جديد على أحد حجوزاتك.';

/// Foreground (app open) part of FL-NOTIF-01: shows a generic [SnackBar]
/// with a `عرض` action for allowlisted booking events only. Returns whether
/// a banner was shown. Chat and unknown events show nothing.
bool showForegroundBookingNotification({
  required Map<String, dynamic> data,
  required ScaffoldMessengerState? messenger,
  required void Function(BookingNotificationTapIntent intent) onOpen,
}) {
  final intent = BookingNotificationTapIntent.tryParse(data);
  if (intent == null || messenger == null) return false;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text(foregroundBookingNotificationText),
        action: SnackBarAction(label: 'عرض', onPressed: () => onOpen(intent)),
      ),
    );
  return true;
}

/// Background/terminated part of FL-NOTIF-01.
///
/// Display in this state is owned by the OS and depends on the backend
/// sending a `notification` block alongside the minimal `data` payload —
/// that is BE-NOTIF-01 (PR #112), which must merge/deploy before background
/// visibility can be claimed. Without #112 the payload is data-only and a
/// background message is intentionally invisible; this handler must not
/// invent a local notification to compensate. Its only job is to make sure
/// Firebase is initialized in the background isolate for allowlisted booking
/// events, without logging or persisting any payload data. Initialization
/// failure is swallowed so the background isolate never crashes the process.
///
/// Returns whether Firebase initialization was attempted and succeeded.
Future<bool> handleBackgroundBookingNotification({
  required Map<String, dynamic> data,
  required Future<void> Function() initializeFirebase,
}) async {
  if (BookingNotificationTapIntent.tryParse(data) == null) return false;
  try {
    await initializeFirebase();
    return true;
  } catch (_) {
    return false;
  }
}
