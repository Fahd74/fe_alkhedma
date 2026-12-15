/// Design System Dimension Tokens
///
/// All component dimensions extracted from Figma Design System (Node 1:2).
/// Includes heights, widths, paddings, gaps for all components.
/// Source: Alkhedma Home Services Marketplace
/// Last verified: 2024
///
/// Usage:
/// ```dart
/// Container(height: AppDimensions.buttonHeight)
/// SizedBox(width: AppDimensions.mobileCardWidth)
/// ```
class AppDimensions {
  AppDimensions._(); // Private constructor to prevent instantiation

  // ============================================================================
  // BUTTON DIMENSIONS
  // ============================================================================

  /// Button height - 52px
  static const double buttonHeight = 52.0;

  /// Button default width - 343px (mobile-optimized)
  static const double buttonWidth = 343.0;

  /// Button horizontal padding - 24px
  static const double buttonPaddingH = 24.0;

  /// Button vertical padding - 12px
  static const double buttonPaddingV = 12.0;

  // ============================================================================
  // INPUT FIELD DIMENSIONS
  // ============================================================================

  /// Input field height - 56px
  static const double inputHeight = 56.0;

  /// Input field default width - 382px (mobile-optimized)
  static const double inputWidth = 382.0;

  /// Input field horizontal padding - 15px
  static const double inputPaddingH = 15.0;

  /// Input label cutout padding - 6px
  static const double inputLabelCutPaddingH = 6.0;

  /// Input label floating top position - -12px (relative to container)
  static const double inputLabelFloatingTop = -12.0;

  /// Input label floating top position (focus state) - -13px
  static const double inputLabelFloatingTopFocus = -13.0;

  // ============================================================================
  // STATUS CHIP DIMENSIONS
  // ============================================================================

  /// Status chip dot size - 8×8px
  static const double statusChipDotSize = 8.0;

  /// Status chip horizontal padding - 12px
  static const double statusChipPaddingH = 12.0;

  /// Status chip vertical padding - 4px
  static const double statusChipPaddingV = 4.0;

  /// Status chip gap between text and dot - 8px
  static const double statusChipGap = 8.0;

  // ============================================================================
  // TAB BAR DIMENSIONS
  // ============================================================================

  /// Tab bar total height - 74px
  static const double tabBarHeight = 74.0;

  /// Tab bar width - 358px
  static const double tabBarWidth = 358.0;

  /// Tab bar padding - 8px
  static const double tabBarPadding = 8.0;

  /// Tab bar gap between items - 4px
  static const double tabBarGap = 4.0;

  /// Tab item height - 56px
  static const double tabItemHeight = 56.0;

  /// Tab icon size - 28×28px
  static const double tabIconSize = 28.0;

  /// Tab item gap between icon and label - 4px
  static const double tabItemGap = 4.0;

  // ============================================================================
  // CARD DIMENSIONS
  // ============================================================================

  /// Standard mobile card width - 343px
  static const double mobileCardWidth = 343.0;

  /// Card padding - 16px
  static const double cardPadding = 16.0;

  /// Card content gap - 12px (quote card sections)
  static const double cardContentGap = 12.0;

  // ============================================================================
  // QUOTE CARD SPECIFIC
  // ============================================================================

  /// Quote card width - 343px
  static const double quoteCardWidth = 343.0;

  /// Quote card padding - 16px
  static const double quoteCardPadding = 16.0;

  /// Quote card sections gap - 12px
  static const double quoteCardGap = 12.0;

  // ============================================================================
  // NEGOTIATION ITEM DIMENSIONS
  // ============================================================================

  /// Negotiation item width - 343px
  static const double negotiationItemWidth = 343.0;

  /// Negotiation item padding - 16px
  static const double negotiationItemPadding = 16.0;

  /// Negotiation item gap between price and details - 16px
  static const double negotiationItemGap = 16.0;

  // ============================================================================
  // BORDER WIDTHS
  // ============================================================================

  /// Standard border width - 1px
  static const double borderWidth = 1.0;

  /// Thick border width - 1.5px (secondary buttons, borders)
  static const double borderWidthThick = 1.5;

  /// Focus border width - 2px (input focus state)
  static const double borderWidthFocus = 2.0;
}
