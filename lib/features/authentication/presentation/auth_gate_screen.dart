import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_state_view.dart';
import '../application/auth_cubit.dart';
import 'sign_in_screen.dart';

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) {
      if (state.isCheckingSession) {
        return const Scaffold(
          body: AppLoadingState(label: 'جارٍ التحقق من الجلسة'),
        );
      }
      if (state.sessionCheckFailed) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppErrorState(
                    message: state.errorMessage ?? 'تعذر التحقق من الحساب.',
                    onRetry: context.read<AuthCubit>().restoreSession,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton(
                    onPressed: () => context.go('/auth/sign-in'),
                    child: const Text('الانتقال لتسجيل الدخول'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (state.account == null) return const SignInScreen();

      return Scaffold(
        appBar: AppBar(
          title: const Text('سوق الخدمات المنزلية'),
          actions: [
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: () async {
                await context.read<AuthCubit>().signOut();
              },
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('أهلًا ${state.account!.fullName}'),
              const SizedBox(height: AppSpacing.sm),
              Text(state.account!.isCustomer ? 'حساب عميل' : 'حساب مقدم خدمة'),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                expand: false,
                label: 'اختبار إشعارات FCM',
                onPressed: () => context.push('/fcm-poc'),
                leading: const Icon(Icons.notifications_active_outlined),
              ),
            ],
          ),
        ),
      );
    },
  );
}
