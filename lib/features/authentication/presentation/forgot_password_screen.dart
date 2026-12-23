import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/tokens/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/auth_cubit.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) => AuthPage(
      title: 'استعادة كلمة المرور',
      subtitle:
          'أدخل بريدك الإلكتروني وسنرسل لك رابطًا لإعادة تعيين كلمة المرور إذا كان الحساب مسجلًا لدينا.',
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
            if (state.notice != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthMessage(message: state.notice!, isError: false),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'إرسال رابط الاستعادة',
              isLoading: state.isLoading,
              onPressed: state.isLoading
                  ? null
                  : () {
                      if (_formKey.currentState?.validate() ?? false) {
                        context.read<AuthCubit>().sendPasswordResetEmail(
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
