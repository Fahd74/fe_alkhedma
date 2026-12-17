import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/auth_cubit.dart';
import 'auth_widgets.dart';

class RegistrationVerificationScreen extends StatefulWidget {
  const RegistrationVerificationScreen({super.key});

  @override
  State<RegistrationVerificationScreen> createState() =>
      _RegistrationVerificationScreenState();
}

class _RegistrationVerificationScreenState
    extends State<RegistrationVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  Timer? _timer;
  int _codeSeconds = 300;
  int _resendSeconds = 60;
  bool _expiring = false;

  @override
  void initState() {
    super.initState();
    if (!context.read<AuthCubit>().hasRegistrationDraft) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/auth/register');
      });
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _tick() {
    if (!mounted || _expiring) return;
    if (_codeSeconds <= 1) {
      _expiring = true;
      _timer?.cancel();
      _expireChallenge();
      return;
    }
    setState(() {
      _codeSeconds--;
      if (_resendSeconds > 0) _resendSeconds--;
    });
  }

  Future<void> _expireChallenge() async {
    await context.read<AuthCubit>().expireRegistrationChallenge();
    if (mounted) context.go('/auth/register');
  }

  Future<void> _resendCode() async {
    await context.read<AuthCubit>().resendRegistrationCode();
    if (!mounted || context.read<AuthCubit>().state.errorMessage != null) {
      return;
    }
    _code.clear();
    setState(() {
      _codeSeconds = 300;
      _resendSeconds = 60;
      _expiring = false;
    });
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  String _maskedEmail(String? value) {
    if (value == null || !value.contains('@')) return 'بريدك الإلكتروني';
    final parts = value.split('@');
    final name = parts.first;
    final masked = name.length < 3
        ? '${name[0]}••'
        : '${name.substring(0, 2)}•••';
    return '$masked@${parts.last}';
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        previous.account != current.account && current.account != null,
    listener: (context, state) => context.go('/'),
    builder: (context, state) => AuthPage(
      title: 'تأكيد البريد الإلكتروني',
      subtitle:
          'أدخل الرمز المكوّن من 6 أرقام الذي أرسلناه إلى ${_maskedEmail(context.read<AuthCubit>().registrationEmail)}',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'رمز التحقق',
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) => RegExp(r'^\d{6}$').hasMatch(value ?? '')
                  ? null
                  : 'اكتب الرمز المكوّن من 6 أرقام.',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'تنتهي صلاحية الرمز خلال ${_formatDuration(_codeSeconds)}',
              textAlign: TextAlign.center,
              style: AppTypography.captionRegular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthMessage(message: state.errorMessage!),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'تأكيد وإنشاء الحساب',
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthCubit>().verifyRegistrationCode(
                          _code.text.trim(),
                        );
                      }
                    },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: state.isLoading || _resendSeconds > 0
                  ? null
                  : _resendCode,
              child: Text(
                _resendSeconds > 0
                    ? 'إعادة إرسال الرمز بعد ${_formatDuration(_resendSeconds)}'
                    : 'إعادة إرسال الرمز',
              ),
            ),
            TextButton(
              onPressed: state.isLoading
                  ? null
                  : () async {
                      await context.read<AuthCubit>().cancelRegistration();
                      if (context.mounted) context.go('/auth/register');
                    },
              child: const Text('إلغاء والعودة للتسجيل'),
            ),
          ],
        ),
      ),
    ),
  );
}

class PasswordResetRequestScreen extends StatefulWidget {
  const PasswordResetRequestScreen({super.key});

  @override
  State<PasswordResetRequestScreen> createState() =>
      _PasswordResetRequestScreenState();
}

class _PasswordResetRequestScreenState
    extends State<PasswordResetRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        current.passwordResetChallengeSent &&
        !previous.passwordResetChallengeSent,
    listener: (context, state) => context.go('/auth/reset-password'),
    builder: (context, state) => AuthPage(
      title: 'استعادة كلمة المرور',
      subtitle: 'هنبعت رمز تحقق إلى بريدك الإلكتروني إذا كان مسجلًا لدينا.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'البريد الإلكتروني',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              maxLength: 254,
              validator: validateAuthEmail,
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthMessage(message: state.errorMessage!),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'إرسال رمز الاستعادة',
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthCubit>().requestPasswordResetCode(
                          _email.text,
                        );
                      }
                    },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: state.isLoading
                  ? null
                  : () => context.go('/auth/sign-in'),
              child: const Text('العودة لتسجيل الدخول'),
            ),
          ],
        ),
      ),
    ),
  );
}

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Timer? _timer;
  int _codeSeconds = 300;
  int _resendSeconds = 60;
  bool _hidePassword = true;
  bool _hideConfirmation = true;

  @override
  void initState() {
    super.initState();
    if (!context.read<AuthCubit>().hasPasswordResetChallenge) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/auth/forgot-password');
      });
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_codeSeconds > 0) _codeSeconds--;
        if (_resendSeconds > 0) _resendSeconds--;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _resendCode() async {
    await context.read<AuthCubit>().resendPasswordResetCode();
    if (!mounted || context.read<AuthCubit>().state.errorMessage != null) {
      return;
    }
    _code.clear();
    setState(() {
      _codeSeconds = 300;
      _resendSeconds = 60;
    });
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        previous.notice != current.notice && current.notice != null,
    listener: (context, state) => context.go('/auth/sign-in'),
    builder: (context, state) => AuthPage(
      title: 'تعيين كلمة مرور جديدة',
      subtitle: 'أدخل رمز البريد الإلكتروني واكتب كلمة مرور جديدة.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'رمز التحقق',
              controller: _code,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.next,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) => RegExp(r'^\d{6}$').hasMatch(value ?? '')
                  ? null
                  : 'اكتب الرمز المكوّن من 6 أرقام.',
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _codeSeconds > 0
                  ? 'تنتهي صلاحية الرمز خلال ${_formatDuration(_codeSeconds)}'
                  : 'قد تكون صلاحية الرمز انتهت. اطلب رمزًا جديدًا.',
              textAlign: TextAlign.center,
              style: AppTypography.captionRegular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'كلمة المرور الجديدة',
              controller: _password,
              obscureText: _hidePassword,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              maxLength: 256,
              validator: validateAuthPassword,
              suffixIcon: IconButton(
                tooltip: _hidePassword
                    ? 'إظهار كلمة المرور'
                    : 'إخفاء كلمة المرور',
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'تأكيد كلمة المرور الجديدة',
              controller: _confirmation,
              obscureText: _hideConfirmation,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              maxLength: 256,
              validator: (value) {
                final error = validateAuthPassword(_password.text);
                if (error != null) return 'اكتب كلمة المرور الجديدة أولًا.';
                if (value != _password.text) {
                  return 'كلمتا المرور غير متطابقتين.';
                }
                return null;
              },
              suffixIcon: IconButton(
                tooltip: _hideConfirmation
                    ? 'إظهار كلمة المرور'
                    : 'إخفاء كلمة المرور',
                onPressed: () =>
                    setState(() => _hideConfirmation = !_hideConfirmation),
                icon: Icon(
                  _hideConfirmation
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthMessage(message: state.errorMessage!),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'تغيير كلمة المرور',
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthCubit>().completePasswordReset(
                          code: _code.text.trim(),
                          newPassword: _password.text,
                        );
                      }
                    },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: state.isLoading || _resendSeconds > 0
                  ? null
                  : _resendCode,
              child: Text(
                _resendSeconds > 0
                    ? 'إعادة إرسال الرمز بعد ${_formatDuration(_resendSeconds)}'
                    : 'إعادة إرسال الرمز',
              ),
            ),
            TextButton(
              onPressed: state.isLoading
                  ? null
                  : () async {
                      await context.read<AuthCubit>().cancelPasswordReset();
                      if (context.mounted) context.go('/auth/sign-in');
                    },
              child: const Text('إلغاء والعودة لتسجيل الدخول'),
            ),
          ],
        ),
      ),
    ),
  );
}

String _formatDuration(int seconds) {
  final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
  final remainder = (seconds % 60).toString().padLeft(2, '0');
  return '$minutes:$remainder';
}
