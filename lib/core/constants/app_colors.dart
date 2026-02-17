import 'package:flutter/material.dart';

/// App color palette migrated from Android HungryPath.
///
/// This class provides both light and dark theme colors used throughout
/// the HungryPath application. Colors are organized by purpose and
/// derived from the original Android Material theme.
class AppColors {
  AppColors._();

  // Primary Gradient (Splash Screen)
  static const Color gradientStart = Color(0xFFFF6B35); // Warm Orange
  static const Color gradientEnd = Color(0xFFFF9F1C);   // Golden Orange

  // Brand Colors - HungryPath 2.0
  static const Color primary = Color(0xFFFF6B35);       // Warm Orange
  static const Color primaryDark = Color(0xFFFFB59C);   // Light Coral (for Dark Mode)
  static const Color secondary = Color(0xFF00A896);     // Teal
  static const Color secondaryDark = Color(0xFF80CBC4); // Light Teal
  
  // Material Palette - Light Theme (from Kotlin theme)
  static const Color purple80 = Color(0xFFD0BCFF);
  static const Color purpleGrey80 = Color(0xFFCCC2DC);
  static const Color pink80 = Color(0xFFEFB8C8);

  static const Color purple40 = Color(0xFF6650A4);
  static const Color purpleGrey40 = Color(0xFF625B71);
  static const Color pink40 = Color(0xFF7D5260);

  // Legacy Material colors (from colors.xml)
  static const Color purple200 = Color(0xFFBB86FC);
  static const Color purple500 = Color(0xFF6200EE);
  static const Color purple700 = Color(0xFF3700B3);
  static const Color teal200 = Color(0xFF03DAC5);
  static const Color teal700 = Color(0xFF018786);

  // Status Colors (work in both themes)
  static const Color openNow = Color(0xFF4CAF50);
  static const Color closed = Color(0xFFF44336);
  static const Color signupLink = Color(0xFF4CAF50);
  static const Color loginLink = Color(0xFF2196F3);

  // Light Theme - Neutral Colors
  static const Color textPrimary = Color(0xFF1A1A1A);   // Softer Black
  static const Color textSecondary = Color(0xFF666666); // Warm Grey
  static const Color inputBorder = Color(0xFFE0E0E0);
  static const Color inputBackground = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFFAFAFA);    // Off-white
  static const Color surface = Color(0xFFFFFFFF);

  // Dark Theme - Neutral Colors
  static const Color darkTextPrimary = Color(0xFFEDEDED);
  static const Color darkTextSecondary = Color(0xFFA0A0A0);
  static const Color darkInputBorder = Color(0xFF404040);
  static const Color darkInputBackground = Color(0xFF2C2C2C);
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E2E);
  static const Color darkSurfaceVariant = Color(0xFF2A2A35);

  // Logo color (location pin)
  static const Color logoPinRed = Color(0xFFFF6B35);    // Match Primary
}

/// Gradient definitions used in the application.
class AppGradients {
  AppGradients._();

  /// Splash screen gradient from blue to yellow.
  static const LinearGradient splashGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.gradientStart, AppColors.gradientEnd],
  );
}

/// Extension on BuildContext to provide theme-aware colors.
///
/// This extension automatically selects the correct color based on the current
/// theme brightness (light/dark mode).
///
/// Usage:
/// ```dart
/// Container(
///   color: context.appColors.surface,
///   child: Text('Hello', style: TextStyle(color: context.appColors.textPrimary)),
/// )
/// ```
extension AppColorsExtension on BuildContext {
  /// Access theme-aware colors
  _AppColorsTheme get appColors => _AppColorsTheme(this);
}

/// Theme-aware color accessor class.
///
/// Provides the correct color variant based on current theme brightness.
class _AppColorsTheme {
  const _AppColorsTheme(this._context);

  final BuildContext _context;

  bool get _isDark => Theme.of(_context).brightness == Brightness.dark;

  // Text colors
  Color get textPrimary =>
      _isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

  Color get textSecondary =>
      _isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;

  // Surface colors
  Color get background =>
      _isDark ? AppColors.darkBackground : AppColors.background;

  Color get surface => _isDark ? AppColors.darkSurface : AppColors.surface;

  Color get surfaceVariant =>
      _isDark ? AppColors.darkSurfaceVariant : AppColors.surface;

  // Input colors
  Color get inputBackground =>
      _isDark ? AppColors.darkInputBackground : AppColors.inputBackground;

  Color get inputBorder =>
      _isDark ? AppColors.darkInputBorder : AppColors.inputBorder;

  // Card colors (using surface variant for dark mode)
  Color get cardBackground =>
      _isDark ? AppColors.darkSurfaceVariant : Colors.white;

  // Overlay colors (for modals, bottom sheets)
  Color get overlay => _isDark ? AppColors.darkSurface : Colors.white;

  // Inverse colors (for elements that need to stand out)
  Color get onPrimary => Colors.white;

  Color get onSurface => textPrimary;

  Color get onSurfaceVariant => textSecondary;

  // Divider color
  Color get divider => _isDark
      ? AppColors.darkInputBorder
      : AppColors.inputBorder;

  // Icon color (default)
  Color get icon => _isDark
      ? AppColors.darkTextSecondary
      : AppColors.textSecondary;
}
