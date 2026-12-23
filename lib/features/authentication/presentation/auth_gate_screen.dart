import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_tab_bar.dart';
import '../../discovery/presentation/customer_shell_screen.dart';
import '../application/auth_cubit.dart';
import 'sign_in_screen.dart';

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({this.initialTab = AppTab.home, super.key});

  /// Customer-shell tab to open first (`/?tab=bookings` after a booking
  /// is created); ignored for provider accounts.
  final AppTab initialTab;

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class AuthenticatedAppRoute extends StatefulWidget {
  const AuthenticatedAppRoute({
    required this.child,
    this.providerOnly = false,
    this.customerOnly = false,
    super.key,
  });

  final Widget child;
  final bool providerOnly;
  final bool customerOnly;

  @override
  State<AuthenticatedAppRoute> createState() => _AuthenticatedAppRouteState();
}

class _AuthenticatedAppRouteState extends State<AuthenticatedAppRoute> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthCubit>().restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        previous.account == null && current.account != null,
    listener: (context, state) => _completeAuthenticatedEntry(context),
    builder: (context, state) {
      if (state.isCheckingSession) {
        return const Scaffold(body: AppLoadingState());
      }
      if (state.sessionCheckFailed) {
        return Scaffold(
          body: AppErrorState(
            message: state.errorMessage ?? 'تعذر التحقق من الحساب.',
            onRetry: context.read<AuthCubit>().restoreSession,
          ),
        );
      }
      final account = state.account;
      if (account == null) return const SignInScreen();
      if ((widget.providerOnly && !account.isProvider) ||
          (widget.customerOnly && !account.isCustomer)) {
        final message = widget.customerOnly && !account.isCustomer
            ? 'هذه الصفحة متاحة للعملاء فقط.'
            : 'هذه الصفحة متاحة لمقدمي الخدمة فقط.';
        return Scaffold(
          appBar: AppBar(title: const Text('غير مسموح بالدخول')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'العودة للرئيسية',
                    expand: false,
                    onPressed: () => context.go('/'),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return widget.child;
    },
  );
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
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        previous.account == null && current.account != null,
    listener: (context, state) => _completeAuthenticatedEntry(context),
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
      if (state.account!.isCustomer) {
        final ownerUid = state.ownerUid ?? state.account!.accountId;
        return CustomerShellScreen(
          key: ValueKey('$ownerUid-${widget.initialTab.name}'),
          account: state.account!,
          ownerUid: ownerUid,
          initialTab: widget.initialTab,
          onSignOut: () => context.read<AuthCubit>().signOut(),
        );
      }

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
        // Scrollable: the provider entries (including reviews/replies)
        // overflow short screens in a fixed centered column.
        body: SingleChildScrollView(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('أهلًا ${state.account!.fullName}'),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  state.account!.isCustomer ? 'حساب عميل' : 'حساب مقدم خدمة',
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (kDebugMode) ...[
                  AppButton(
                    expand: false,
                    label: 'اختبار إشعارات FCM',
                    onPressed: () => context.push('/fcm-poc'),
                    leading: const Icon(Icons.notifications_active_outlined),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (state.account!.isProvider) ...[
                  AppButton(
                    expand: false,
                    label: 'طلبات الحجز الواردة',
                    onPressed: () => context.push('/provider/bookings'),
                    leading: const Icon(Icons.inbox_outlined),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    expand: false,
                    label: 'جدول الحجوزات',
                    onPressed: () => context.push('/provider/schedule'),
                    leading: const Icon(Icons.calendar_month_outlined),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    expand: false,
                    label: 'تقييمات العملاء والردود',
                    onPressed: () => context.push(
                      '/providers/${Uri.encodeComponent(state.account!.accountId)}',
                    ),
                    leading: const Icon(Icons.star_outline_rounded),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    expand: false,
                    label: 'سجل الحجوزات',
                    onPressed: () => context.push('/bookings/history'),
                    leading: const Icon(Icons.history_rounded),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    expand: false,
                    label: 'إعداد ملف مقدم الخدمة',
                    onPressed: () => context.push('/provider-setup'),
                    leading: const Icon(Icons.person_outline),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _completeAuthenticatedEntry(BuildContext context) async {
  await context.read<AuthCubit>().onAuthenticatedHomeShown(
    showPermissionExplanation: () async {
      final accepted = await showAppDialog<bool>(
        context: context,
        title: 'إشعارات تحديثات الحجوزات',
        content: const Text(
          'فعّل الإشعارات لتعرف التحديثات المهمة عن طلبات الخدمات وحالة '
          'الحجز. يمكنك تغيير الإذن لاحقًا من إعدادات Android.',
        ),
        confirmLabel: 'متابعة',
        cancelLabel: 'ليس الآن',
        onConfirm: () => Navigator.of(context).pop(true),
      );
      return accepted ?? false;
    },
  );
}
