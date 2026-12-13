import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum AppStatus {
  pending,
  accepted,
  onTheWay,
  inProgress,
  completed,
  rejected,
  cancelled,
  expired,
}

class AppStatusChip extends StatelessWidget {
  const AppStatusChip({required this.status, super.key});

  final AppStatus status;

  String get _label => switch (status) {
    AppStatus.pending => 'قيد المراجعة',
    AppStatus.accepted => 'مقبول',
    AppStatus.onTheWay => 'في الطريق',
    AppStatus.inProgress => 'جاري التنفيذ',
    AppStatus.completed => 'مكتمل',
    AppStatus.rejected => 'مرفوض',
    AppStatus.cancelled => 'ملغي',
    AppStatus.expired => 'منتهي',
  };

  Color get _tint => switch (status) {
    AppStatus.pending => AppColors.tintWarning,
    AppStatus.accepted => AppColors.tintInfo,
    AppStatus.onTheWay => AppColors.tintBrand,
    AppStatus.inProgress => AppColors.tintProgress,
    AppStatus.completed => AppColors.tintSuccess,
    AppStatus.rejected => AppColors.tintDanger,
    AppStatus.cancelled => AppColors.tintNeutral,
    AppStatus.expired => AppColors.tintNeutral,
  };

  String get _dotAsset => switch (status) {
    AppStatus.pending => 'assets/icons/status_dot_pending.svg',
    AppStatus.accepted => 'assets/icons/status_dot_accepted.svg',
    AppStatus.onTheWay => 'assets/icons/status_dot_on_the_way.svg',
    AppStatus.inProgress => 'assets/icons/status_dot_in_progress.svg',
    AppStatus.completed => 'assets/icons/status_dot_completed.svg',
    AppStatus.rejected => 'assets/icons/status_dot_rejected.svg',
    AppStatus.cancelled ||
    AppStatus.expired => 'assets/icons/status_dot_cancelled_expired.svg',
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'الحالة: $_label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.statusChipPaddingH,
            vertical: AppDimensions.statusChipPaddingV,
          ),
          decoration: BoxDecoration(
            color: _tint,
            borderRadius: AppRadius.fullBorderRadius,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                _dotAsset,
                width: AppDimensions.statusChipDotSize,
                height: AppDimensions.statusChipDotSize,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                _label,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
