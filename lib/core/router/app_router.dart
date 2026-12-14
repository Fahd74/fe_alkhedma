import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_state_view.dart';

class AppRoutes {
  static const String home = '/';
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
  ],
);

class _FoundationShellScreen extends StatelessWidget {
  const _FoundationShellScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سوق الخدمات المنزلية'),
      ),
      body: const Center(
        child: Text('تم تهيئة الأساسيات بنجاح'),
      ),
    );
  }
}
