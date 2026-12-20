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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  Object? startupError;
  try {
    await FirebaseConfiguration.initialize();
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
  @override
  void initState() {
    super.initState();
    final coordinator = widget.notificationTapCoordinator;
    if (coordinator != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_startNotificationTapCoordinator(coordinator));
      });
    }
  }

  @override
  void dispose() {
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
