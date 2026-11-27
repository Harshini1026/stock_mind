import 'package:flutter/material.dart';

/// App color palette matching the requirement:
/// Material 3 warm green and white palette (primary green around #2E7D32,
/// light green surface, white background, high contrast).
class AppColors {
  AppColors._();

  // Primary warm greens
  static const Color primaryGreen = Color(0xFF2E7D32);
  static const Color primaryDark = Color(0xFF1B5E20);
  static const Color primaryLight = Color(0xFF4CAF50);

  // Surfaces & Backgrounds
  static const Color background = Color(0xFFFFFFFF);
  static const Color surfaceLightGreen = Color(0xFFF1F8E9); // Light green surface tint
  static const Color surfaceGreenContainer = Color(0xFFDCEDC8);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color surfaceCardAlt = Color(0xFFF8FAF7);

  // Secondary & Accents
  static const Color secondary = Color(0xFF388E3C);
  static const Color secondaryContainer = Color(0xFFE8F5E9);
  static const Color tertiary = Color(0xFF558B2F);

  // High Contrast Text & Icon Colors
  static const Color textPrimary = Color(0xFF1B1D1A);
  static const Color textSecondary = Color(0xFF424940);
  static const Color textMuted = Color(0xFF6F796F);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Status & Alert Colors (high contrast)
  static const Color alertRed = Color(0xFFC62828);
  static const Color alertRedLight = Color(0xFFFFEBEE);
  static const Color warningOrange = Color(0xFFE65100);
  static const Color warningOrangeLight = Color(0xFFFFF3E0);
  static const Color successGreen = Color(0xFF2E7D32);

  // Borders & Dividers
  static const Color border = Color(0xFFDCE2D9);
  static const Color outline = Color(0xFF727970);
  static const Color outlineVariant = Color(0xFFC2C8BC);
}
