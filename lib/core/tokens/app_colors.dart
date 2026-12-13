import 'dart:ui';

/// Design System Color Tokens
///
/// All color values extracted from Figma Design System (Node 1:2).
/// Source: Alkhedma Home Services Marketplace
/// Last verified: 2024
///
/// Usage:
/// ```dart
/// Container(color: AppColors.brandPrimary)
/// Text(style: TextStyle(color: AppColors.textPrimary))
/// ```
class AppColors {
  AppColors._(); // Private constructor to prevent instantiation

  // ============================================================================
  // BRAND COLORS
  // ============================================================================

  /// Primary brand color - Orange
  /// Used for: buttons, focus states, active elements
  /// Hex: #F17E07
  static const Color brandPrimary = Color(0xFFF17E07);

  // ============================================================================
  // TEXT COLORS
  // ============================================================================

  /// Primary text color - Almost black
  /// Used for: main content, headings
  /// Hex: #1C1C1C
  static const Color textPrimary = Color(0xFF1C1C1C);

  /// Secondary text color - 60% opacity black
  /// Used for: hints, captions, secondary information
  /// RGBA: rgba(28,28,28,0.6)
  static const Color textSecondary = Color(0x991C1C1C);

  /// Text on brand background - White
  /// Used for: text on primary buttons
  static const Color textOnBrand = Color(0xFFFFFFFF);

  // ============================================================================
  // BACKGROUND COLORS
  // ============================================================================

  /// Screen background - Off-white
  /// Used for: main screen background
  /// Hex: #FDFDFD
  static const Color bgScreen = Color(0xFFFDFDFD);

  /// Surface background - White
  /// Used for: cards, dialogs, elevated surfaces
  static const Color bgSurface = Color(0xFFFFFFFF);

  // ============================================================================
  // BORDER COLORS
  // ============================================================================

  /// Default border color - Light gray
  /// Used for: card borders, dividers
  /// Hex: #E5E5E5
  static const Color borderDefault = Color(0xFFE5E5E5);

  /// Soft brand border - 50% opacity orange
  /// Used for: customer negotiation items
  /// RGBA: rgba(241,126,7,0.5)
  static const Color borderBrandSoft = Color(0x80F17E07);

  // ============================================================================
  // STATUS COLORS
  // ============================================================================

  /// Danger/Error color - Red
  /// Used for: error states, reject actions, danger buttons
  /// Hex: #E5484D
  static const Color statusDanger = Color(0xFFE5484D);

  // ============================================================================
  // STATE COLORS (Disabled)
  // ============================================================================

  /// Disabled brand color - 40% opacity orange
  /// Used for: disabled primary buttons
  /// RGBA: rgba(241,126,7,0.4)
  static const Color stateDisabledBrand = Color(0x66F17E07);

  /// Disabled danger color - 40% opacity red
  /// Used for: disabled danger buttons
  /// RGBA: rgba(229,72,77,0.4)
  static const Color stateDisabledDanger = Color(0x66E5484D);

  // ============================================================================
  // STATUS TINT COLORS (14% opacity backgrounds for status chips)
  // ============================================================================

  /// Warning tint - For Pending status
  /// RGBA: rgba(255,178,0,0.14)
  static const Color tintWarning = Color(0x24FFB200);

  /// Info tint - For Accepted status
  /// RGBA: rgba(0,132,255,0.14)
  static const Color tintInfo = Color(0x240084FF);

  /// Brand tint - For OnTheWay status
  /// RGBA: rgba(241,126,7,0.14)
  static const Color tintBrand = Color(0x24F17E07);

  /// Progress tint - For InProgress status
  /// RGBA: rgba(13,52,84,0.14)
  static const Color tintProgress = Color(0x240D3454);

  /// Success tint - For Completed status
  /// RGBA: rgba(47,163,107,0.14)
  static const Color tintSuccess = Color(0x242FA36B);

  /// Danger tint - For Rejected status
  /// RGBA: rgba(229,72,77,0.14)
  static const Color tintDanger = Color(0x24E5484D);

  /// Neutral tint - For Cancelled and Expired statuses
  /// RGBA: rgba(28,28,28,0.14)
  static const Color tintNeutral = Color(0x241C1C1C);

  // ============================================================================
  // GLASS/TRANSLUCENT EFFECTS
  // ============================================================================

  /// Glass input fill - 10% white
  /// Used for: input field backgrounds with blur
  /// RGBA: rgba(255,255,255,0.1)
  static const Color glassInputFill = Color(0x1AFFFFFF);

  /// Glass bar fill - 18% brand orange
  /// Used for: tab bar background with blur
  /// RGBA: rgba(241,126,7,0.18)
  static const Color glassBarFill = Color(0x2EF17E07);

  /// Glass stroke light - 70% white
  /// Used for: tab bar border
  /// RGBA: rgba(255,255,255,0.7)
  static const Color glassStrokeLight = Color(0xB3FFFFFF);

  /// Glass active tab - 90% white
  /// Used for: active tab background
  /// RGBA: rgba(255,255,255,0.9)
  static const Color glassActiveTab = Color(0xE6FFFFFF);

  // ============================================================================
  // STATUS DOT COLORS (For reference - actual dots are SVG assets)
  // ============================================================================

  /// Pending dot color - Yellow
  /// Hex: #FFB200
  static const Color dotPending = Color(0xFFFFB200);

  /// Accepted dot color - Blue
  /// Hex: #0084FF
  static const Color dotAccepted = Color(0xFF0084FF);

  /// OnTheWay dot color - Orange (brand primary)
  /// Hex: #F17E07
  static const Color dotOnTheWay = brandPrimary;

  /// InProgress dot color - Dark Blue
  /// Hex: #0D3454
  static const Color dotInProgress = Color(0xFF0D3454);

  /// Completed dot color - Green
  /// Hex: #2FA36B
  static const Color dotCompleted = Color(0xFF2FA36B);

  /// Rejected dot color - Red (status danger)
  /// Hex: #E5484D
  static const Color dotRejected = statusDanger;

  /// Cancelled/Expired dot color - Gray (text primary)
  /// Hex: #1C1C1C
  static const Color dotCancelledExpired = textPrimary;
}
