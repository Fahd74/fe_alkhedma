/// Design System Spacing Tokens
///
/// Spacing values from the approved Figma Design System.
/// Source: Alkhedma Home Services Marketplace
///
/// Usage:
/// ```dart
/// Padding(padding: EdgeInsets.all(AppSpacing.md))
/// Gap(AppSpacing.sm)
/// ```
class AppSpacing {
  AppSpacing._(); // Private constructor to prevent instantiation

  /// Extra Small spacing - 4px
  /// Used for: tight gaps between small elements (tab items, chip content)
  static const double xs = 4.0;

  /// Small spacing - 8px
  /// Used for: gaps within components (tab bar padding, status chip gap)
  static const double sm = 8.0;

  /// Medium spacing - 12px
  /// Used for: standard gaps and padding (cards, button vertical padding)
  static const double md = 12.0;

  /// Large spacing - 16px
  /// Used for: larger padding (cards, negotiation items, sections)
  static const double lg = 16.0;

  /// Extra large spacing - 20px.
  static const double xl = 20.0;

  /// 2x extra large spacing - 24px.
  static const double xxl = 24.0;
}
