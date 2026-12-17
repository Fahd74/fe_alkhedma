import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/auth_cubit.dart';
import 'auth_widgets.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _hidePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        previous.account != current.account && current.account != null,
    listener: (context, state) => context.go('/'),
    builder: (context, state) => AuthPage(
      title: 'تسجيل الدخول',
      subtitle: 'سجّل دخولك لمتابعة خدماتك',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'البريد الإلكتروني',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              maxLength: 254,
              validator: validateAuthEmail,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'كلمة المرور',
              controller: _passwordController,
              obscureText: _hidePassword,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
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
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: state.isLoading
                    ? null
                    : () => context.go('/auth/forgot-password'),
                child: const Text('نسيت كلمة المرور؟'),
              ),
            ),
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AuthMessage(message: state.errorMessage!),
            ],
            if (state.notice != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AuthMessage(message: state.notice!, isError: false),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'دخول',
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthCubit>().signIn(
                          _emailController.text,
                          _passwordController.text,
                        );
                      }
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            AuthLink(
              prefix: 'ليس لديك حساب؟',
              label: 'إنشاء حساب',
              onPressed: () => context.go('/auth/register'),
            ),
          ],
        ),
      ),
    ),
  );
}
