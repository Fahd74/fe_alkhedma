import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/app_button.dart';
import '../widgets/app_card.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_negotiation_item.dart';
import '../widgets/app_quote_card.dart';
import '../widgets/app_state_view.dart';
import '../widgets/app_status_chip.dart';
import '../widgets/app_tab_bar.dart';
import '../widgets/app_text_field.dart';

class AppComponentPreviewScreen extends StatefulWidget {
  const AppComponentPreviewScreen({super.key});

  @override
  State<AppComponentPreviewScreen> createState() =>
      _AppComponentPreviewScreenState();
}

class _AppComponentPreviewScreenState extends State<AppComponentPreviewScreen> {
  AppTab _selectedTab = AppTab.home;
  AppTab _selectedProviderTab = AppTab.requests;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('معاينة عناصر التصميم')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text('نظام التصميم', style: AppTypography.headingSection),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('الأزرار'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton(
                  label: 'أساسي',
                  onPressed: () => _showMessage('تم الضغط على الزر الأساسي'),
                ),
                AppButton(
                  label: 'ثانوي',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _showMessage('تم الضغط على الزر الثانوي'),
                ),
                AppButton(
                  label: 'تعطيل',
                  variant: AppButtonVariant.danger,
                  onPressed: null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('حقل إدخال'),
            const AppTextField(label: 'الاسم', hint: 'اكتب الاسم'),
            const SizedBox(height: AppSpacing.md),
            const AppTextField(
              label: 'البريد الإلكتروني',
              hint: 'name@example.com',
              keyboardType: TextInputType.emailAddress,
              errorText: 'تحقق من صيغة البريد الإلكتروني',
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('بطاقات وعروض'),
            AppQuoteCard(
              amount: 'EGP 450',
              minimumNote: 'الحد الأدنى للعرض 300 جنيه',
              explanation: 'التكلفة تشمل قطع الغيار والعمالة حسب وصف المشكلة.',
              onSecondaryAction: () => _showMessage('فتح مسار التفاوض'),
              onPrimaryAction: () => _showMessage('قبول العرض'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppQuoteCard(
              type: AppQuoteType.counteroffer,
              amount: 'EGP 420',
              timeLabel: 'منذ دقيقة',
              minimumNote: 'الحد الأدنى للعرض 300 جنيه',
              explanation: 'السعر المعدل للخدمة حسب تفاصيل الطلب.',
              onSecondaryAction: () => _showMessage('بدء تفاوض جديد'),
              onPrimaryAction: () => _showMessage('قبول السعر'),
            ),
            const SizedBox(height: AppSpacing.md),
            const AppNegotiationItem(
              sender: 'مقدم الخدمة',
              amount: 'EGP 400',
              message: 'السعر المقترح للخدمة',
            ),
            const SizedBox(height: AppSpacing.md),
            const AppCard(
              child: Text(
                'بطاقة محتوى مشتركة',
                style: AppTypography.inputLabel,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('حالات الحجز'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final status in AppStatus.values)
                  AppStatusChip(status: status),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('حالات المحتوى'),
            const AppLoadingState(),
            const SizedBox(height: AppSpacing.xl),
            const AppEmptyState(
              title: 'لا توجد رسائل بعد',
              description:
                  'ابدأ المحادثة بتعريف مختصر بالمشكلة. المحادثة للتواصل فقط؛ السعر والموعد يتمان من داخل الحجز.',
            ),
            const SizedBox(height: AppSpacing.xl),
            AppErrorState(
              message: 'تعذر تحميل البيانات، حاول مرة أخرى',
              onRetry: () => _showMessage('تم طلب إعادة التحميل'),
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('الحوار'),
            AppButton(
              label: 'عرض حوار تأكيد',
              variant: AppButtonVariant.secondary,
              onPressed: () => showAppDialog<void>(
                context: context,
                title: 'تأكيد الإجراء',
                content: const Text('هل تريد المتابعة؟'),
                confirmLabel: 'تأكيد',
                onConfirm: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            _sectionTitle('التنقل'),
            AppTabBar(
              selected: _selectedTab,
              onSelected: (tab) => setState(() => _selectedTab = tab),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTabBar(
              role: AppTabRole.provider,
              selected: _selectedProviderTab,
              onSelected: (tab) => setState(() => _selectedProviderTab = tab),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Text(
              'ألوان وخطوط من نظام التصميم',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Wrap(
              spacing: AppSpacing.sm,
              children: [
                _ColorSample(color: AppColors.brandPrimary, label: 'أساسي'),
                _ColorSample(color: AppColors.statusDanger, label: 'تنبيه'),
                _ColorSample(color: AppColors.dotCompleted, label: 'مكتمل'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Text(title, style: AppTypography.inputLabel),
  );

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ColorSample extends StatelessWidget {
  const _ColorSample({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: CircleAvatar(backgroundColor: color),
      label: Text(label),
    );
  }
}
