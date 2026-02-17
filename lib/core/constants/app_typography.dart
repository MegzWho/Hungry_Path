import 'package:flutter/material.dart';

/// Typography tokens for consistent text styling across the app.
///
/// These complement the Material 3 text theme and provide commonly
/// used text style variations.
///
/// Usage:
/// ```dart
/// Text('Title', style: AppTypography.headingLarge(context))
/// Text('Body', style: AppTypography.bodyMedium(context))
/// ```
abstract final class AppTypography {
  // Font family constants
  static const String fontFamily = 'Roboto';

  // Font size tokens
  static const double fontSizeXs = 10;
  static const double fontSizeSm = 12;
  static const double fontSizeMd = 14;
  static const double fontSizeLg = 16;
  static const double fontSizeXl = 18;
  static const double fontSizeXxl = 20;
  static const double fontSizeHeading = 24;
  static const double fontSizeDisplay = 32;

  // Line height multipliers
  static const double lineHeightTight = 1.2;
  static const double lineHeightNormal = 1.5;
  static const double lineHeightRelaxed = 1.75;

  // Letter spacing
  static const double letterSpacingTight = -0.5;
  static const double letterSpacingNormal = 0;
  static const double letterSpacingWide = 0.5;

  // ============ Display Styles ============

  /// Large display text (32px, bold)
  static TextStyle displayLarge(BuildContext context) =>
      Theme.of(context).textTheme.displayLarge ??
      const TextStyle(
        fontSize: fontSizeDisplay,
        fontWeight: FontWeight.bold,
        height: lineHeightTight,
      );

  /// Medium display text (28px, bold)
  static TextStyle displayMedium(BuildContext context) =>
      Theme.of(context).textTheme.displayMedium ??
      const TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        height: lineHeightTight,
      );

  // ============ Heading Styles ============

  /// Large heading (24px, bold)
  static TextStyle headingLarge(BuildContext context) =>
      Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ) ??
      const TextStyle(
        fontSize: fontSizeHeading,
        fontWeight: FontWeight.bold,
        height: lineHeightTight,
      );

  /// Medium heading (20px, semibold)
  static TextStyle headingMedium(BuildContext context) =>
      Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeXxl,
        fontWeight: FontWeight.w600,
        height: lineHeightTight,
      );

  /// Small heading (18px, semibold)
  static TextStyle headingSmall(BuildContext context) =>
      Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeXl,
        fontWeight: FontWeight.w600,
        height: lineHeightNormal,
      );

  // ============ Title Styles ============

  /// Large title (18px, semibold)
  static TextStyle titleLarge(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeXl,
        fontWeight: FontWeight.w600,
        height: lineHeightNormal,
      );

  /// Medium title (16px, semibold)
  static TextStyle titleMedium(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeLg,
        fontWeight: FontWeight.w600,
        height: lineHeightNormal,
      );

  /// Small title (14px, semibold)
  static TextStyle titleSmall(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeMd,
        fontWeight: FontWeight.w600,
        height: lineHeightNormal,
      );

  // ============ Body Styles ============

  /// Large body text (16px, normal)
  static TextStyle bodyLarge(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge ??
      const TextStyle(
        fontSize: fontSizeLg,
        fontWeight: FontWeight.normal,
        height: lineHeightNormal,
      );

  /// Medium body text (14px, normal) - default body style
  static TextStyle bodyMedium(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium ??
      const TextStyle(
        fontSize: fontSizeMd,
        fontWeight: FontWeight.normal,
        height: lineHeightNormal,
      );

  /// Small body text (12px, normal)
  static TextStyle bodySmall(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall ??
      const TextStyle(
        fontSize: fontSizeSm,
        fontWeight: FontWeight.normal,
        height: lineHeightNormal,
      );

  // ============ Label Styles ============

  /// Large label (14px, medium weight)
  static TextStyle labelLarge(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge ??
      const TextStyle(
        fontSize: fontSizeMd,
        fontWeight: FontWeight.w500,
        height: lineHeightNormal,
      );

  /// Medium label (12px, medium weight)
  static TextStyle labelMedium(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium ??
      const TextStyle(
        fontSize: fontSizeSm,
        fontWeight: FontWeight.w500,
        height: lineHeightNormal,
      );

  /// Small label (10px, medium weight)
  static TextStyle labelSmall(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall ??
      const TextStyle(
        fontSize: fontSizeXs,
        fontWeight: FontWeight.w500,
        height: lineHeightNormal,
      );

  // ============ Special Styles ============

  /// Caption text for metadata (12px, secondary color)
  static TextStyle caption(BuildContext context) {
    final theme = Theme.of(context);
    return theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ) ??
        TextStyle(
          fontSize: fontSizeSm,
          fontWeight: FontWeight.normal,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        );
  }

  /// Overline text (10px, uppercase, wide letter spacing)
  static TextStyle overline(BuildContext context) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: fontSizeXs,
      fontWeight: FontWeight.w500,
      letterSpacing: letterSpacingWide,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
    );
  }

  /// Button text (14px, semibold)
  static TextStyle button(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ) ??
      const TextStyle(
        fontSize: fontSizeMd,
        fontWeight: FontWeight.w600,
        height: lineHeightNormal,
      );

  /// Error text (12px, error color)
  static TextStyle error(BuildContext context) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: fontSizeSm,
      fontWeight: FontWeight.normal,
      color: theme.colorScheme.error,
    );
  }

  /// Link text (inherits size, primary color, underline)
  static TextStyle link(BuildContext context, {double? fontSize}) {
    final theme = Theme.of(context);
    return TextStyle(
      fontSize: fontSize ?? fontSizeMd,
      fontWeight: FontWeight.w500,
      color: theme.colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: theme.colorScheme.primary,
    );
  }

  // ============ Utility Methods ============

  /// Create a text style with custom color
  static TextStyle withColor(TextStyle style, Color color) =>
      style.copyWith(color: color);

  /// Create a text style with custom weight
  static TextStyle withWeight(TextStyle style, FontWeight weight) =>
      style.copyWith(fontWeight: weight);

  /// Create a text style with bold weight
  static TextStyle bold(TextStyle style) =>
      style.copyWith(fontWeight: FontWeight.bold);

  /// Create a text style with semibold weight
  static TextStyle semibold(TextStyle style) =>
      style.copyWith(fontWeight: FontWeight.w600);

  /// Create a text style with italic style
  static TextStyle italic(TextStyle style) =>
      style.copyWith(fontStyle: FontStyle.italic);

  /// Create a text style with underline decoration
  static TextStyle underline(TextStyle style) =>
      style.copyWith(decoration: TextDecoration.underline);

  /// Create a text style with strikethrough decoration
  static TextStyle strikethrough(TextStyle style) =>
      style.copyWith(decoration: TextDecoration.lineThrough);
}
