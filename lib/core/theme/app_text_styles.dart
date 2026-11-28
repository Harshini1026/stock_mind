import 'package:flutter/material.dart';

/// StockMind typography adhering strictly to:
/// - Offline font assets: Plus Jakarta Sans with Noto Sans Tamil fallback
/// - Accessible sizing: Body 16, Titles 20+, Labels 14+ minimum
/// - Tamil-friendly line height (1.4 - 1.5) to avoid clipping diacritics
/// - Tabular figures for financial and inventory statistics
class AppTextStyles {
  AppTextStyles._();

  static const String primaryFontFamily = 'PlusJakartaSans';
  static const List<String> fontFallbackChain = ['NotoSansTamil', 'sans-serif'];

  // ---------------------------------------------------------------------------
  // Display Styles (32+ for hero stats, greetings)
  // ---------------------------------------------------------------------------
  static const TextStyle displayLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.3,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 1.3,
  );

  static const TextStyle displaySmall = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 1.35,
  );

  // ---------------------------------------------------------------------------
  // Headline & Title Styles (20 and above)
  // ---------------------------------------------------------------------------
  static const TextStyle headlineLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    height: 1.35,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.38,
  );

  static const TextStyle headlineSmall = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  // ---------------------------------------------------------------------------
  // Body Styles (16 for standard readable store usage)
  // ---------------------------------------------------------------------------
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.5, // Slightly larger line-height for Tamil script
    letterSpacing: 0.1,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0.1,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 14, // readable secondary text
    fontWeight: FontWeight.w400,
    height: 1.45,
    letterSpacing: 0.1,
  );

  // ---------------------------------------------------------------------------
  // Label Styles (14 minimum for touch targets and badges)
  // ---------------------------------------------------------------------------
  static const TextStyle labelLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.35,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 1.35,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
    height: 1.35,
  );

  // ---------------------------------------------------------------------------
  // Tabular Numbers for Money & Inventory Statistics
  // ---------------------------------------------------------------------------
  static const TextStyle statNumber = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.25,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle currencyNumber = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.25,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const TextStyle metricLarge = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fontFallbackChain,
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  /// Generates a complete Material 3 TextTheme themed for the given ColorScheme
  static TextTheme buildTextTheme(ColorScheme colors) {
    return TextTheme(
      displayLarge: displayLarge.copyWith(color: colors.onSurface),
      displayMedium: displayMedium.copyWith(color: colors.onSurface),
      displaySmall: displaySmall.copyWith(color: colors.onSurface),
      headlineLarge: headlineLarge.copyWith(color: colors.onSurface),
      headlineMedium: headlineMedium.copyWith(color: colors.onSurface),
      headlineSmall: headlineSmall.copyWith(color: colors.onSurface),
      titleLarge: titleLarge.copyWith(color: colors.onSurface),
      titleMedium: titleMedium.copyWith(color: colors.onSurface),
      titleSmall: titleSmall.copyWith(color: colors.onSurface),
      bodyLarge: bodyLarge.copyWith(color: colors.onSurface),
      bodyMedium: bodyMedium.copyWith(color: colors.onSurface),
      bodySmall: bodySmall.copyWith(color: colors.onSurfaceVariant),
      labelLarge: labelLarge.copyWith(color: colors.onSurface),
      labelMedium: labelMedium.copyWith(color: colors.onSurface),
      labelSmall: labelSmall.copyWith(color: colors.onSurfaceVariant),
    );
  }
}
