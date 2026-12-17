import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/theme/app_theme.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/di/injection_container.dart';
import 'core/firebase/firebase_configuration.dart';
import 'core/router/app_router.dart';
import 'core/storage/cache_refresh_lifecycle.dart';
import 'core/storage/cache_refresh_coordinator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'features/authentication/application/auth_cubit.dart';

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

  runApp(FeAlkhedmaApp(startupError: startupError));
}

class FeAlkhedmaApp extends StatelessWidget {
  const FeAlkhedmaApp({super.key, this.startupError});

  final Object? startupError;

  @override
  Widget build(BuildContext context) {
    if (startupError != null || !sl.isRegistered<AuthCubit>()) {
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
