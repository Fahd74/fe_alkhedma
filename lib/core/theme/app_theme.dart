import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandPrimary,
      primary: AppColors.brandPrimary,
      error: AppColors.statusDanger,
      surface: AppColors.bgSurface,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Cairo',
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.bgScreen,
      textTheme: TextTheme(
        titleLarge: AppTypography.headingSection.copyWith(
          color: AppColors.textPrimary,
        ),
        titleMedium: AppTypography.titleMedium.copyWith(
          color: AppColors.textPrimary,
        ),
        bodyLarge: AppTypography.inputLabel.copyWith(
          color: AppColors.textPrimary,
        ),
        bodyMedium: AppTypography.bodySmall.copyWith(
          color: AppColors.textPrimary,
        ),
        bodySmall: AppTypography.captionRegular.copyWith(
          color: AppColors.textSecondary,
        ),
        labelLarge: AppTypography.buttonLabel,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          backgroundColor: AppColors.brandPrimary,
          foregroundColor: AppColors.textOnBrand,
          disabledBackgroundColor: AppColors.stateDisabledBrand,
          textStyle: AppTypography.buttonLabel,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xxl,
            vertical: AppSpacing.md,
          ),
          shape: const StadiumBorder(),
          side: const BorderSide(color: AppColors.brandPrimary, width: 1.5),
          foregroundColor: AppColors.brandPrimary,
          textStyle: AppTypography.buttonLabel,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.glassInputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        labelStyle: AppTypography.inputLabel.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: AppTypography.inputLabel.copyWith(
          color: AppColors.brandPrimary,
        ),
        hintStyle: AppTypography.inputLabel.copyWith(
          color: AppColors.textSecondary,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorderRadius,
          borderSide: const BorderSide(color: AppColors.brandPrimary),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorderRadius,
          borderSide: const BorderSide(color: AppColors.brandPrimary),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorderRadius,
          borderSide: const BorderSide(color: AppColors.brandPrimary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorderRadius,
          borderSide: const BorderSide(color: AppColors.statusDanger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mediumBorderRadius,
          borderSide: const BorderSide(color: AppColors.statusDanger, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorderRadius,
          side: const BorderSide(color: AppColors.borderDefault),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.largeBorderRadius,
        ),
        titleTextStyle: AppTypography.headingSection.copyWith(
          color: AppColors.textPrimary,
        ),
        contentTextStyle: AppTypography.inputLabel.copyWith(
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}
