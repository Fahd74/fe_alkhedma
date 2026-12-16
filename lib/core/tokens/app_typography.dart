import 'package:flutter/material.dart';

/// Design System Typography Tokens
///
/// Text styles for the approved Figma Design System.
/// Cairo is used for Arabic UI; Poppins is used for Latin prices.
///
/// Usage:
/// ```dart
/// Text('تأكيد', style: AppTypography.buttonLabel)
/// Text('EGP 450', style: AppTypography.priceLarge)
/// ```
class AppTypography {
  AppTypography._(); // Private constructor to prevent instantiation

  // ============================================================================
  // BUTTON TEXT STYLE
  // ============================================================================

  /// Button Label
  /// Font: Cairo Bold, 16px, 24px line height
  /// Used for: button text across all button variants
  static const TextStyle buttonLabel = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w700, // Bold
    fontVariations: [FontVariation('wght', 700)],
    fontSize: 16,
    height: 24 / 16, // Line height 24px
    letterSpacing: 0,
  );

  /// Bold title used for empty and error states.
  static const TextStyle titleMedium = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    fontSize: 18,
    height: 28 / 18,
    letterSpacing: 0,
  );

  /// Large screen title used by the Provider setup flow (Figma 22px / 34px).
  static const TextStyle titleLarge = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    fontSize: 22,
    height: 34 / 22,
    letterSpacing: 0,
  );

  /// Bold small label used for selected tabs and negotiation senders.
  static const TextStyle bodySmallStrong = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
    fontSize: 13,
    height: 20 / 13,
    letterSpacing: 0,
  );

  // ============================================================================
  // HEADING STYLES
  // ============================================================================

  /// Section Heading
  /// Font: Cairo SemiBold, 17px, 26px line height
  /// Used for: section titles, card headers
  static const TextStyle headingSection = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w600, // SemiBold
    fontSize: 17,
    height: 26 / 17, // Line height 26px
    letterSpacing: 0,
  );

  // ============================================================================
  // BODY TEXT STYLES
  // ============================================================================

  /// Body Small
  /// Font: Cairo Medium, 13px, 20px line height
  /// Used for: small body text, tabs, status chips, negotiation sender names
  static const TextStyle bodySmall = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w500, // Medium
    fontSize: 13,
    height: 20 / 13, // Line height 20px
    letterSpacing: 0,
  );

  // ============================================================================
  // INPUT FIELD STYLES
  // ============================================================================

  /// Input Label & Value
  /// Font: Cairo Medium, 14px, 22px line height
  /// Used for: input field labels and entered values
  static const TextStyle inputLabel = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w500, // Medium
    fontSize: 14,
    height: 22 / 14, // Line height 22px
    letterSpacing: 0,
  );

  // ============================================================================
  // CAPTION STYLES
  // ============================================================================

  /// Caption Regular
  /// Font: Cairo Regular, 12px, 18px line height
  /// Used for: timestamps, hints, captions, floor notes
  static const TextStyle captionRegular = TextStyle(
    fontFamily: 'Cairo',
    fontWeight: FontWeight.w400, // Regular
    fontSize: 12,
    height: 18 / 12, // Line height 18px
    letterSpacing: 0,
  );

  // ============================================================================
  // PRICE/NUMBER STYLES (Poppins for Latin numerals)
  // ============================================================================

  /// Price Small (Negotiation)
  /// Font: Poppins SemiBold, 17px, 24px line height
  /// Used for: negotiation item prices
  static const TextStyle priceSmall = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600, // SemiBold
    fontSize: 17,
    height: 24 / 17, // Line height 24px
    letterSpacing: 0,
  );

  /// Price Large (Quote Card)
  /// Font: Poppins SemiBold, 28px, 36px line height
  /// Used for: quote card main price display
  static const TextStyle priceLarge = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600, // SemiBold
    fontSize: 28,
    height: 36 / 28, // Line height 36px
    letterSpacing: 0,
  );

  // ============================================================================
  // HELPER METHODS (for color variants)
  // ============================================================================

  /// Apply color to any text style
  ///
  /// Example:
  /// ```dart
  /// Text('Hello', style: AppTypography.withColor(AppTypography.bodySmall, AppColors.textPrimary))
  /// ```
  static TextStyle withColor(TextStyle baseStyle, Color color) {
    return baseStyle.copyWith(color: color);
  }

  /// Apply opacity to any text style
  ///
  /// Example:
  /// ```dart
  /// Text('Disabled', style: AppTypography.withOpacity(AppTypography.buttonLabel, 0.5))
  /// ```
  static TextStyle withOpacity(TextStyle baseStyle, double opacity) {
    return baseStyle.copyWith(
      color: (baseStyle.color ?? const Color(0xFF000000)).withValues(
        alpha: opacity,
      ),
    );
  }
}
