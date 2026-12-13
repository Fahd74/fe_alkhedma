# POC-FCM-01 — FCM token, test push, and Android permission

## Scope

This PoC obtains an FCM token for the installed Android app and receives a test
push. The app requests notification permission only after the user presses the
explicit request button. After a request is denied, the attempt is recorded and
the app does not prompt again automatically; the user can change the permission
in Android settings.

The app does not send business-event notifications. Those sends remain a
Backend responsibility and happen only after a successful business commit.

## Local Firebase configuration

Use a Firebase test project on the Spark plan. From Firebase Project settings,
register the Android app using the application ID in `android/app/build.gradle.kts`.
Use its non-secret Android client values to run the app:

```powershell
& 'C:\flutter\bin\flutter.bat' run `
  --dart-define=FIREBASE_API_KEY=YOUR_API_KEY `
  --dart-define=FIREBASE_APP_ID=YOUR_APP_ID `
  --dart-define=FIREBASE_PROJECT_ID=YOUR_PROJECT_ID `
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=YOUR_SENDER_ID
```

Replace the example values with the Android app values from Firebase Project
settings. They are client configuration identifiers; never use service-account
credentials or server keys.

Do not use Firebase Admin credentials, service-account keys, or server FCM
credentials in this Flutter app. Do not commit credentials or real device tokens.

## Device verification record

Complete this section after a physical Android run.

| Scenario | Device / Android version | Steps | Result / evidence |
|---|---|---|---|
| Permission allowed | OPPO CPH1823 / Android 10 (API 29) | Open the FCM test screen and allow notifications. Confirm the masked token appears. | Verified 2026-12-13: app showed that the device was registered in FCM; the token was not added to this repository. |
| Test push received | OPPO CPH1823 / Android 10 (API 29) | Send a test notification to the device token from the Firebase Console while the app is open. | Verified 2026-12-13: Firebase Console test send was followed by an Android logcat entry for `FlutterFirebaseMessagingReceiver` handling `com.google.android.c2dm.intent.RECEIVE` (16:39 Cairo time). No device token or credentials were recorded. |
| Permission denied | OPPO CPH1823 / Android 10 (API 29) | Clear app data or reinstall, request once, then deny. | Not run on-device. The denied/disabled state and the explicit-request-only behavior are documented above and implemented in the test screen. |
| No repeat prompt | OPPO CPH1823 / Android 10 (API 29) | Relaunch the app after denial. Confirm no automatic prompt; verify the denied state remains documented. | Not run on-device. The one-time request marker is persisted locally; denied state remains documented above. |
