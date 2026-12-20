import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/config/firebase_app_configuration.dart';
import 'core/theme/app_theme.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/di/injection_container.dart';
import 'core/firebase/firebase_configuration.dart';
import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/storage/cache_refresh_lifecycle.dart';
import 'core/storage/cache_refresh_coordinator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'features/authentication/application/auth_cubit.dart';
import 'features/booking/data/booking_remote_data_source.dart';
import 'features/booking/data/booking_repository_impl.dart';
import 'features/booking/presentation/booking_notification_details_page.dart';
import 'features/notifications/application/notification_tap_coordinator.dart';
import 'features/notifications/application/notification_tap_handler.dart';
import 'features/notifications/application/notification_tap_navigator.dart';
import 'features/notifications/application/foreground_booking_notification.dart';

final GlobalKey<ScaffoldMessengerState> _rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Background/terminated handler (FL-NOTIF-01). Visibility in this state is
/// OS-owned and depends on BE-NOTIF-01 (PR #112) sending the generic Arabic
/// `notification` block next to the minimal `data` payload; merge/deploy
/// #112 before claiming background display. This PR is the explicit
/// foreground part plus this registration — see
/// [handleBackgroundBookingNotification].
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) =>
    handleBackgroundBookingNotification(
      data: message.data,
      initializeFirebase: FirebaseConfiguration.initialize,
    );

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  Object? startupError;
  try {
    await FirebaseConfiguration.initialize();
    if (FirebaseAppConfiguration.isConfigured) {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }
    await initDependencies(
      includeBookingDependencies: true,
      includeNotificationDependencies: true,
    );
  } catch (error) {
    startupError = error;
  }

  runApp(
    FeAlkhedmaApp(
      startupError: startupError,
      notificationTapCoordinator:
          startupError == null && FirebaseAppConfiguration.isConfigured
              ? _createNotificationTapCoordinator()
              : null,
    ),
  );
}

NotificationTapCoordinator _createNotificationTapCoordinator() {
  final apiClient = sl<ApiClient>();
  final repository = BookingRepositoryImpl(BookingRemoteDataSource(apiClient));
  return NotificationTapCoordinator(
    handler: NotificationTapHandler(
      FirebaseNotificationTapMessageSource(FirebaseMessaging.instance),
    ),
    destination: NotificationTapNavigator(
      router: appRouter,
      restoreSession: _restoreAuthSessionForNotification,
      loadBookingPage: (bookingId) async => BookingNotificationDetailsPage(
        booking: await repository.getBookingDetails(bookingId),
        repository: repository,
      ),
    ),
  );
}

Future<void> _restoreAuthSessionForNotification() async {
  final authCubit = sl<AuthCubit>();
  await authCubit.restoreSession();
  if (authCubit.state.isCheckingSession) {
    await authCubit.stream.firstWhere((state) => !state.isCheckingSession);
  }
}

class FeAlkhedmaApp extends StatefulWidget {
  const FeAlkhedmaApp({
    super.key,
    this.startupError,
    this.notificationTapCoordinator,
  });

  final Object? startupError;
  final NotificationTapCoordinator? notificationTapCoordinator;

  @override
  State<FeAlkhedmaApp> createState() => _FeAlkhedmaAppState();
}

class _FeAlkhedmaAppState extends State<FeAlkhedmaApp> {
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;

  @override
  void initState() {
    super.initState();
    final coordinator = widget.notificationTapCoordinator;
    if (coordinator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_startNotificationTapCoordinator(coordinator));
      });
      _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen(
        (message) => showForegroundBookingNotification(
          data: message.data,
          messenger: _rootScaffoldMessengerKey.currentState,
          onOpen: coordinator.openIntent,
        ),
      );
    }
  }

  @override
  void dispose() {
    final foregroundSub = _foregroundMessageSubscription;
    if (foregroundSub != null) unawaited(foregroundSub.cancel());
    final coordinator = widget.notificationTapCoordinator;
    if (coordinator != null) unawaited(coordinator.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.startupError != null || !sl.isRegistered<AuthCubit>()) {
      return MaterialApp(
        title: 'سوق الخدمات المنزلية',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light,
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'تعذر بدء تشغيل التطبيق حاليًا. يرجى التحقق من إعدادات البيئة والمحاولة مرة أخرى.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return BlocProvider.value(
      value: sl<AuthCubit>(),
      child: MaterialApp.router(
        scaffoldMessengerKey: _rootScaffoldMessengerKey,
        title: 'سوق الخدمات المنزلية',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.light,
        routerConfig: appRouter,
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: CacheRefreshLifecycle(
              coordinator: sl<CacheRefreshCoordinator>(),
              connectivity: sl<Connectivity>(),
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}

Future<void> _startNotificationTapCoordinator(
  NotificationTapCoordinator coordinator,
) async {
  try {
    await coordinator.start();
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'notification tap integration',
      ),
    );
  }
}
