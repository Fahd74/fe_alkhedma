import 'package:flutter/material.dart';

/// Design System Border Radius Tokens
///
/// All border radius values extracted from Figma Design System (Node 1:2).
/// Source: Alkhedma Home Services Marketplace
/// Last verified: 2024
///
/// Usage:
/// ```dart
/// Container(decoration: BoxDecoration(borderRadius: AppRadius.md))
/// ClipRRect(borderRadius: AppRadius.full)
/// ```
class AppRadius {
  AppRadius._(); // Private constructor to prevent instantiation

  /// Medium radius - 15px
  /// Used for: input fields, tabs, negotiation items
  static const double md = 15.0;
  static const BorderRadius mediumBorderRadius = BorderRadius.all(
    Radius.circular(md),
  );

  /// Large radius - 20px
  /// Used for: cards, tab bar, quote cards
  static const double lg = 20.0;
  static const BorderRadius largeBorderRadius = BorderRadius.all(
    Radius.circular(lg),
  );

  /// Full radius - 100px (fully rounded)
  /// Used for: buttons, status chips (pill shape)
  static const double full = 100.0;
  static const BorderRadius fullBorderRadius = BorderRadius.all(
    Radius.circular(full),
  );
}
