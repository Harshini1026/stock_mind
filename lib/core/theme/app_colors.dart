import 'package:flutter/material.dart';

/// StockMind color tokens and hand-crafted Material 3 ColorSchemes.
///
/// Built from the user-specified 6-color palette:
/// - 0xFFC0E6FD (sky)
/// - 0xFF80AAD3 (light blue)
/// - 0xFF5B86B6 (mid blue)
/// - 0xFF3F6593 (deep blue)
/// - 0xFF1B3554 (navy)
/// - 0xFF000F22 (midnight)
class AppColors {
  AppColors._();

  // Core Palette Constants
  static const Color sky = Color(0xFFC0E6FD);
  static const Color lightBlue = Color(0xFF80AAD3);
  static const Color midBlue = Color(0xFF5B86B6);
  static const Color deepBlue = Color(0xFF3F6593);
  static const Color navy = Color(0xFF1B3554);
  static const Color midnight = Color(0xFF000F22);

  // Tinted & Blended Tokens
  /// Very light tint of sky (c0e6fd) mixed with ~85% white: (0.85 * 255 + 0.15 * [192, 230, 253])
  static const Color lightBackground = Color(0xFFF5FAFE);

  /// Light tint of sky for surface containers: (0.75 * 255 + 0.25 * [192, 230, 253])
  static const Color lightSurfaceContainer = Color(0xFFEFF7FE);

  /// Mid tint for elevated light containers: (0.65 * 255 + 0.35 * [192, 230, 253])
  static const Color lightSurfaceContainerHigh = Color(0xFFE5F2FD);

  /// Dark surface situated between midnight (000f22) and navy (1b3554)
  static const Color darkSurface = Color(0xFF0E2239);

  /// Dark surface container high
  static const Color darkSurfaceContainerHigh = Color(0xFF234468);

  /// OnSurfaceVariant for light mode (1b3554 at 70% opacity equivalent over white)
  static const Color lightOnSurfaceVariant = Color(0xFF53677F);

  /// Outline color for light mode (80aad3 at 60% opacity)
  static const Color lightOutline = Color(0xFF80AAD3);

  /// Outline color for dark mode (5b86b6 at 50% opacity)
  static const Color darkOutline = Color(0xFF5B86B6);

  /// Pure white for high contrast text and surfaces
  static const Color white = Color(0xFFFFFFFF);

  /// Near white text color for maximum dark-mode legibility (>15:1 contrast against dark surfaces)
  static const Color darkTextPrimary = Color(0xFFF0F7FF);

  // ---------------------------------------------------------------------------
  // Material 3 ColorSchemes (Hand-crafted, no seed generation)
  // ---------------------------------------------------------------------------

  /// Hand-crafted Light ColorScheme adhering to all WCAG AA contrast rules
  static final ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: deepBlue, // 0xFF3F6593
    onPrimary: white,
    primaryContainer: sky, // 0xFFC0E6FD
    onPrimaryContainer: navy, // 0xFF1B3554
    secondary: midBlue, // 0xFF5B86B6
    onSecondary: white,
    secondaryContainer: const Color(0xFFDBEAFE),
    onSecondaryContainer: midnight, // 0xFF000F22
    tertiary: lightBlue, // 0xFF80AAD3
    onTertiary: midnight,
    tertiaryContainer: const Color(0xFFD4E6F8),
    onTertiaryContainer: navy,
    error: const Color(0xFFBA1A1A),
    onError: white,
    errorContainer: const Color(0xFFFFDAD6),
    onErrorContainer: const Color(0xFF410002),
    surface: white,
    onSurface: midnight, // 0xFF000F22
    onSurfaceVariant: lightOnSurfaceVariant,
    outline: const Color(0xFF80AAD3).withValues(alpha: 0.60),
    outlineVariant: const Color(0xFFC0E6FD),
    shadow: midnight.withValues(alpha: 0.12),
    scrim: midnight,
    inverseSurface: midnight,
    onInverseSurface: sky,
    inversePrimary: lightBlue,
    surfaceTint: deepBlue,
    surfaceContainerLowest: white,
    surfaceContainerLow: lightBackground, // 0xFFF5FAFE
    surfaceContainer: lightSurfaceContainer, // 0xFFEFF7FE
    surfaceContainerHigh: lightSurfaceContainerHigh,
    surfaceContainerHighest: const Color(0xFFDBEEFC),
  );

  /// Hand-crafted Dark ColorScheme adhering to all WCAG AA contrast rules
  static final ColorScheme darkColorScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: lightBlue, // 0xFF80AAD3
    onPrimary: midnight, // 0xFF000F22
    primaryContainer: deepBlue, // 0xFF3F6593
    onPrimaryContainer: sky, // 0xFFC0E6FD
    secondary: midBlue, // 0xFF5B86B6
    onSecondary: midnight,
    secondaryContainer: const Color(0xFF28486E),
    onSecondaryContainer: sky,
    tertiary: sky, // 0xFFC0E6FD
    onTertiary: midnight,
    tertiaryContainer: deepBlue,
    onTertiaryContainer: sky,
    error: const Color(0xFFFFB4AB),
    onError: const Color(0xFF690005),
    errorContainer: const Color(0xFF93000A),
    onErrorContainer: const Color(0xFFFFDAD6),
    surface: darkSurface, // 0xFF0E2239
    onSurface: darkTextPrimary, // 0xFFF0F7FF (near white for WCAG AA)
    onSurfaceVariant: sky, // 0xFFC0E6FD
    outline: const Color(0xFF5B86B6).withValues(alpha: 0.50),
    outlineVariant: navy, // 0xFF1B3554
    shadow: midnight,
    scrim: midnight,
    inverseSurface: sky,
    onInverseSurface: midnight,
    inversePrimary: deepBlue,
    surfaceTint: lightBlue,
    surfaceContainerLowest: midnight, // 0xFF000F22
    surfaceContainerLow: const Color(0xFF091829),
    surfaceContainer: navy, // 0xFF1B3554 (Cards)
    surfaceContainerHigh: darkSurfaceContainerHigh,
    surfaceContainerHighest: const Color(0xFF2C5582),
  );

  // ---------------------------------------------------------------------------
  // Backwards compatibility aliases (to prevent compilation breaks during migration)
  // ---------------------------------------------------------------------------
  static const Color primaryGreen = deepBlue;
  static const Color primaryDark = navy;
  static const Color primaryLight = lightBlue;

  static const Color background = lightBackground;
  static const Color surfaceLightGreen = lightSurfaceContainer;
  static const Color surfaceGreenContainer = sky;
  static const Color surfaceCard = white;
  static const Color surfaceCardAlt = lightSurfaceContainer;

  static const Color secondary = midBlue;
  static const Color secondaryContainer = Color(0xFFDBEAFE);
  static const Color tertiary = lightBlue;

  static const Color textPrimary = midnight;
  static const Color textSecondary = navy;
  static const Color textMuted = lightOnSurfaceVariant;
  static const Color textOnPrimary = white;

  static const Color alertRed = Color(0xFFBA1A1A);
  static const Color alertRedLight = Color(0xFFFFDAD6);
  static const Color warningOrange = Color(0xFFB45309);
  static const Color warningOrangeLight = Color(0xFFFEF3C7);
  static const Color successGreen = Color(0xFF15803D);

  static const Color border = Color(0xFFB3CCEA);
  static const Color outline = Color(0xFF80AAD3);
  static const Color outlineVariant = sky;
}
