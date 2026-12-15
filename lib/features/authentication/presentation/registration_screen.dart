import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/reference_catalogue.dart';
import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../application/auth_cubit.dart';
import '../domain/auth_models.dart';
import 'auth_widgets.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  final _phone = TextEditingController();
  final _cityArea = TextEditingController();
  final _street = TextEditingController();
  final _building = TextEditingController();
  String _role = 'customer';
  String? _governorateId;
  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _loadingCatalogue = true;
  String? _catalogueError;
  List<ReferenceItem> _governorates = const [];

  @override
  void initState() {
    super.initState();
    _loadGovernorates();
  }

  Future<void> _loadGovernorates() async {
    try {
      final catalogue = await ReferenceCatalogue.load();
      if (!mounted) return;
      setState(() {
        _governorates = catalogue.governorates;
        _loadingCatalogue = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingCatalogue = false;
        _catalogueError = 'تعذر تحميل قائمة المحافظات.';
      });
    }
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    _phone.dispose();
    _cityArea.dispose();
    _street.dispose();
    _building.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listenWhen: (previous, current) =>
        (current.registrationChallengeSent &&
            !previous.registrationChallengeSent) ||
        (previous.account != current.account && current.account != null),
    listener: (context, state) =>
        context.go(state.account == null ? '/auth/verify-email' : '/'),
    builder: (context, state) => AuthPage(
      title: 'إنشاء حساب جديد',
      subtitle: 'اختار نوع حسابك واملأ بياناتك',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'نوع الحساب',
              style: AppTypography.inputLabel.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _RoleCard(
                    title: 'عميل',
                    subtitle: 'أبحث عن خدمة',
                    icon: Icons.person_outline_rounded,
                    selected: _role == 'customer',
                    onTap: () => setState(() => _role = 'customer'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _RoleCard(
                    title: 'مقدم خدمة',
                    subtitle: 'أقدم خدماتي',
                    icon: Icons.home_repair_service_outlined,
                    selected: _role == 'provider',
                    onTap: () => setState(() => _role = 'provider'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'الاسم بالكامل',
              controller: _fullName,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              maxLength: 100,
              validator: (value) => (value?.trim().isNotEmpty ?? false)
                  ? null
                  : 'الاسم بالكامل مطلوب.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'البريد الإلكتروني',
              controller: _email,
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
              label: 'تأكيد كلمة المرور',
              controller: _confirmation,
              obscureText: _hideConfirmation,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              maxLength: 256,
              validator: (value) {
                final passwordError = validateAuthPassword(_password.text);
                if (passwordError != null) return 'اكتب كلمة المرور أولًا.';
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
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'رقم الهاتف (اختياري)',
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              textInputAction: TextInputAction.next,
              maxLength: 32,
            ),
            if (_role == 'customer') ...[
              const SizedBox(height: AppSpacing.xxl),
              Text(
                'العنوان الافتراضي',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'مطلوب لإكمال تسجيل حساب العميل.',
                style: AppTypography.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (_loadingCatalogue)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.brandPrimary,
                    ),
                  ),
                )
              else if (_catalogueError != null)
                AuthMessage(message: _catalogueError!)
              else
                DropdownButtonFormField<String>(
                  initialValue: _governorateId,
                  decoration: const InputDecoration(
                    labelText: 'المحافظة',
                    hintText: 'اختار المحافظة',
                  ),
                  items: _governorates
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(_arabicGovernorateName(item)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _governorateId = value),
                  validator: (value) =>
                      value == null ? 'اختار المحافظة.' : null,
                ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'المدينة أو المنطقة',
                controller: _cityArea,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                validator: _required('المدينة أو المنطقة'),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'الشارع',
                controller: _street,
                textInputAction: TextInputAction.next,
                maxLength: 160,
                validator: _required('الشارع'),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'رقم المبنى',
                controller: _building,
                textInputAction: TextInputAction.done,
                maxLength: 32,
                validator: _required('رقم المبنى'),
              ),
            ],
            if (state.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AuthMessage(message: state.errorMessage!),
            ],
            const SizedBox(height: AppSpacing.xxl),
            AppButton(
              label: 'إرسال رمز التحقق',
              isLoading: state.isLoading,
              onPressed:
                  state.isLoading ||
                      (_role == 'customer' &&
                          (_loadingCatalogue || _catalogueError != null))
                  ? null
                  : _submit,
            ),
            const SizedBox(height: AppSpacing.md),
            AuthLink(
              prefix: 'لديك حساب بالفعل؟',
              label: 'تسجيل الدخول',
              onPressed: () => context.go('/auth/sign-in'),
            ),
          ],
        ),
      ),
    ),
  );

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final address = _role == 'customer'
        ? <String, String>{
            'governorateId': _governorateId!,
            'cityArea': _cityArea.text.trim(),
            'street': _street.text.trim(),
            'buildingNumber': _building.text.trim(),
          }
        : null;
    context.read<AuthCubit>().startRegistration(
      RegistrationDraft(
        fullName: _fullName.text.trim(),
        email: _email.text.trim().toLowerCase(),
        password: _password.text,
        role: _role,
        phoneNumber: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
        defaultAddress: address,
      ),
    );
  }

  FormFieldValidator<String> _required(String label) => (value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '$label مطلوب.';
    return null;
  };

  String _arabicGovernorateName(ReferenceItem item) =>
      _governorateTranslations[item.id] ?? item.name;
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$title، $subtitle',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 116),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? AppColors.tintBrand : AppColors.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.brandPrimary : AppColors.borderDefault,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.brandPrimary, size: 26),
            const SizedBox(height: AppSpacing.xs),
            Text(title, style: AppTypography.inputLabel),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTypography.captionRegular.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

const _governorateTranslations = <String, String>{
  'gov-cairo': 'القاهرة',
  'gov-alexandria': 'الإسكندرية',
  'gov-port-said': 'بورسعيد',
  'gov-suez': 'السويس',
  'gov-damietta': 'دمياط',
  'gov-dakahlia': 'الدقهلية',
  'gov-sharqia': 'الشرقية',
  'gov-qalyubia': 'القليوبية',
  'gov-kafr-el-sheikh': 'كفر الشيخ',
  'gov-gharbia': 'الغربية',
  'gov-menoufia': 'المنوفية',
  'gov-beheira': 'البحيرة',
  'gov-ismailia': 'الإسماعيلية',
  'gov-giza': 'الجيزة',
  'gov-beni-suef': 'بني سويف',
  'gov-fayoum': 'الفيوم',
  'gov-minya': 'المنيا',
  'gov-assiut': 'أسيوط',
  'gov-sohag': 'سوهاج',
  'gov-qena': 'قنا',
  'gov-luxor': 'الأقصر',
  'gov-aswan': 'أسوان',
  'gov-red-sea': 'البحر الأحمر',
  'gov-new-valley': 'الوادي الجديد',
  'gov-matrouh': 'مطروح',
  'gov-north-sinai': 'شمال سيناء',
  'gov-south-sinai': 'جنوب سيناء',
};
