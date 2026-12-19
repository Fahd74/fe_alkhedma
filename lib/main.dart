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
import 'core/widgets/app_dialog.dart';
import 'features/authentication/application/auth_cubit.dart';
import 'features/authentication/application/auth_notification_lifecycle.dart';
import 'features/booking/data/booking_remote_data_source.dart';
import 'features/booking/data/booking_repository_impl.dart';
import 'features/booking/presentation/booking_notification_details_page.dart';
import 'features/notifications/application/firebase_notification_permission_session.dart';
import 'features/notifications/application/notification_auth_lifecycle_factory.dart';
import 'features/notifications/application/notification_auth_lifecycle_adapter.dart';
import 'features/notifications/application/notification_permission_login_adapter.dart';
import 'features/notifications/application/notification_tap_coordinator.dart';
import 'features/notifications/application/notification_tap_handler.dart';
import 'features/notifications/application/notification_tap_navigator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  await FirebaseConfiguration.initialize();
  await initDependencies();
  final lifecycle = NotificationAuthLifecycleFactory.create(
    apiClient: sl<ApiClient>(),
    permissionAdapter: NotificationPermissionLoginAdapter(
      FirebaseNotificationPermissionSession(),
    ),
    showPermissionExplanation: _showNotificationPermissionExplanation,
  );
  sl<AuthCubit>().attachNotificationLifecycle(
    _AuthNotificationLifecycleBridge(lifecycle),
  );

  runApp(
    FeAlkhedmaApp(
      notificationTapCoordinator: FirebaseAppConfiguration.isConfigured
          ? _createNotificationTapCoordinator()
          : null,
    ),
  );
}

Future<bool> _showNotificationPermissionExplanation() async {
  final context = appNavigatorKey.currentContext;
  if (context == null) return false;
  final result = await showAppDialog<bool>(
    context: context,
    title: 'تحديثات الحجز',
    content: const Text('فعّل الإشعارات لتصلك تحديثات مهمة عن حجوزاتك.'),
    confirmLabel: 'تفعيل الإشعارات',
    cancelLabel: 'لاحقًا',
    onConfirm: () => Navigator.of(context).pop(true),
  );
  return result ?? false;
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
      restoreSession: sl<AuthCubit>().restoreSession,
      loadBookingPage: (bookingId) async => BookingNotificationDetailsPage(
        booking: await repository.getBookingDetails(bookingId),
        repository: repository,
      ),
    ),
  );
}

class _AuthNotificationLifecycleBridge implements AuthNotificationLifecycle {
  const _AuthNotificationLifecycleBridge(this._adapter);

  final NotificationAuthLifecycleAdapter _adapter;

  @override
  Future<void> onLoginCompleted() async {
    await _adapter.onLoginCompleted();
  }

  @override
  Future<void> onLogoutCompleted() async {
    await _adapter.onLogoutCompleted();
  }
}

class FeAlkhedmaApp extends StatefulWidget {
  const FeAlkhedmaApp({this.notificationTapCoordinator, super.key});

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
            child: child ?? const SizedBox.shrink(),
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
