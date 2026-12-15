import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_dimensions.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

enum AppButtonVariant { primary, secondary, danger }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.expand = true,
    this.semanticLabel,
    this.leading,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool expand;
  final String? semanticLabel;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;
    final color = switch (variant) {
      AppButtonVariant.primary => AppColors.brandPrimary,
      AppButtonVariant.secondary => AppColors.brandPrimary,
      AppButtonVariant.danger => AppColors.statusDanger,
    };
    final foreground = switch (variant) {
      AppButtonVariant.primary => AppColors.textOnBrand,
      AppButtonVariant.secondary => AppColors.textPrimary,
      AppButtonVariant.danger => AppColors.statusDanger,
    };

    final child = Semantics(
      button: true,
      enabled: !disabled,
      label: semanticLabel ?? label,
      child: SizedBox(
        height: AppDimensions.buttonHeight,
        child: Center(
          child: isLoading
              ? SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                    semanticsLabel: 'جارٍ التحميل',
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Text(label, style: AppTypography.buttonLabel),
                  ],
                ),
        ),
      ),
    );

    if (variant == AppButtonVariant.primary) {
      return SizedBox(
        width: expand ? double.infinity : null,
        child: FilledButton(
          onPressed: disabled ? null : onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, AppDimensions.buttonHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.md,
            ),
            shape: const StadiumBorder(),
            backgroundColor: color,
            foregroundColor: foreground,
            disabledForegroundColor: AppColors.textOnBrand,
            disabledBackgroundColor: AppColors.stateDisabledBrand,
            textStyle: AppTypography.buttonLabel,
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      width: expand ? double.infinity : null,
      child: OutlinedButton(
        onPressed: disabled ? null : onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppDimensions.buttonHeight),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          backgroundColor: AppColors.bgSurface,
          side: BorderSide(
            color: disabled
                ? (variant == AppButtonVariant.danger
                      ? AppColors.stateDisabledDanger
                      : AppColors.stateDisabledBrand)
                : color,
            width: 1.5,
          ),
          foregroundColor: foreground,
          disabledForegroundColor: variant == AppButtonVariant.danger
              ? AppColors.statusDanger.withValues(alpha: 0.5)
              : AppColors.textPrimary.withValues(alpha: 0.5),
          textStyle: AppTypography.buttonLabel,
        ),
        child: child,
      ),
    );
  }
}
