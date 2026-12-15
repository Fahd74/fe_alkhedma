import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import 'app_button.dart';
import 'app_card.dart';

enum AppQuoteType { quote, counteroffer }

class AppQuoteCard extends StatelessWidget {
  const AppQuoteCard({
    required this.amount,
    required this.minimumNote,
    required this.explanation,
    required this.onSecondaryAction,
    required this.onPrimaryAction,
    this.type = AppQuoteType.quote,
    this.timeLabel = 'منذ 5 دقائق',
    super.key,
  });

  final AppQuoteType type;
  final String amount;
  final String timeLabel;
  final String minimumNote;
  final String explanation;
  final VoidCallback? onSecondaryAction;
  final VoidCallback? onPrimaryAction;

  bool get _isCounteroffer => type == AppQuoteType.counteroffer;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.quoteCardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            textDirection: TextDirection.ltr,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                timeLabel,
                style: AppTypography.captionRegular.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                _isCounteroffer ? 'عرض مضاد' : 'عرض سعر',
                style: AppTypography.headingSection,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Text(
              amount,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.right,
              style: AppTypography.priceLarge.copyWith(
                color: AppColors.brandPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            minimumNote,
            style: AppTypography.captionRegular.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            explanation,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                child: AppButton(
                  label: _isCounteroffer ? 'عرض مضاد جديد' : 'تفاوض',
                  variant: AppButtonVariant.secondary,
                  onPressed: onSecondaryAction,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: _isCounteroffer ? 'قبول السعر' : 'قبول العرض',
                  onPressed: onPrimaryAction,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
