import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/notifications/presentation/fcm_poc_screen.dart';

import '../widgets/app_state_view.dart';

class AppRoutes {
  static const String home = '/';
  static const String fcmPoc = '/fcm-poc';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  errorBuilder: (context, state) => const Scaffold(
    body: AppErrorState(message: 'الصفحة المطلوبة غير متاحة.'),
  ),
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const _FoundationShellScreen(),
    ),
    GoRoute(
      path: AppRoutes.fcmPoc,
      name: 'fcm-poc',
      builder: (context, state) => const FcmPocScreen(),
    ),
  ],
);

class _FoundationShellScreen extends StatelessWidget {
  const _FoundationShellScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سوق الخدمات المنزلية')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('تم تهيئة الأساسيات بنجاح'),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.pushNamed('fcm-poc'),
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('اختبار إشعارات FCM'),
            ),
          ],
        ),
      ),
    );
  }
}
