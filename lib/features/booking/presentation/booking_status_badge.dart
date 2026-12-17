import 'package:flutter/material.dart';

import '../../../core/tokens/app_colors.dart';
import '../../../core/tokens/app_radius.dart';
import '../../../core/tokens/app_spacing.dart';
import '../../../core/tokens/app_typography.dart';
import '../domain/booking_models.dart';

class BookingStatusBadge extends StatelessWidget {
  const BookingStatusBadge({required this.status, super.key});

  final BookingStatus status;

  String get labelAr => switch (status) {
    BookingStatus.pending => 'قيد المراجعة',
    BookingStatus.clarification => 'بانتظار الاستفسار',
    BookingStatus.accepted => 'مقبول',
    BookingStatus.onTheWay => 'في الطريق',
    BookingStatus.inProgress => 'جاري التنفيذ',
    BookingStatus.completed => 'مكتمل',
    BookingStatus.rejected => 'مرفوض',
    BookingStatus.cancelled => 'ملغي',
  };

  Color get backgroundColor => switch (status) {
    BookingStatus.pending => AppColors.tintWarning,
    BookingStatus.clarification => AppColors.tintInfo,
    BookingStatus.accepted => AppColors.tintBrand,
    BookingStatus.onTheWay => AppColors.tintInfo,
    BookingStatus.inProgress => AppColors.tintProgress,
    BookingStatus.completed => AppColors.tintSuccess,
    BookingStatus.rejected => AppColors.tintDanger,
    BookingStatus.cancelled => AppColors.tintNeutral,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppRadius.fullBorderRadius,
      ),
      child: Text(
        labelAr,
        style: AppTypography.bodySmall.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
