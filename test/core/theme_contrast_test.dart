import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/theme/app_colors.dart';
import 'package:stock_mind/core/theme/app_semantic_colors.dart';

/// Calculates the relative luminance of a color according to WCAG 2.1 specifications.
double _relativeLuminance(Color color) {
  double channelLuminance(double channel) {
    return (channel <= 0.04045)
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  // Use r, g, b values normalized to 0.0 .. 1.0
  final r = channelLuminance(color.r);
  final g = channelLuminance(color.g);
  final b = channelLuminance(color.b);

  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Calculates the contrast ratio between two colors according to WCAG 2.1:
/// (L1 + 0.05) / (L2 + 0.05) where L1 is the lighter of the two colors.
double _contrastRatio(Color c1, Color c2) {
  final l1 = _relativeLuminance(c1);
  final l2 = _relativeLuminance(c2);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('WCAG AA Contrast Tests - Light ColorScheme', () {
    final scheme = AppColors.lightColorScheme;
    final semantic = AppSemanticColors.light;

    test('primary & container text contrast meets WCAG AA (>= 4.5:1)', () {
      final onPrimaryContrast = _contrastRatio(scheme.onPrimary, scheme.primary);
      expect(
        onPrimaryContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onPrimary on primary contrast ($onPrimaryContrast) must be >= 4.5:1',
      );

      final onPrimaryContainerContrast = _contrastRatio(
        scheme.onPrimaryContainer,
        scheme.primaryContainer,
      );
      expect(
        onPrimaryContainerContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onPrimaryContainer on primaryContainer ($onPrimaryContainerContrast) must be >= 4.5:1',
      );
    });

    test('surface & background text contrast meets WCAG AA (>= 4.5:1)', () {
      final onSurfaceContrast = _contrastRatio(scheme.onSurface, scheme.surface);
      expect(
        onSurfaceContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on surface contrast ($onSurfaceContrast) must be >= 4.5:1',
      );

      final onSurfaceOnBgContrast = _contrastRatio(scheme.onSurface, AppColors.lightBackground);
      expect(
        onSurfaceOnBgContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on lightBackground ($onSurfaceOnBgContrast) must be >= 4.5:1',
      );

      final onSurfaceOnContainerContrast = _contrastRatio(
        scheme.onSurface,
        scheme.surfaceContainer,
      );
      expect(
        onSurfaceOnContainerContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on surfaceContainer ($onSurfaceOnContainerContrast) must be >= 4.5:1',
      );

      final onSurfaceVariantContrast = _contrastRatio(
        scheme.onSurfaceVariant,
        scheme.surface,
      );
      expect(
        onSurfaceVariantContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurfaceVariant on surface ($onSurfaceVariantContrast) must be >= 4.5:1',
      );
    });

    test('semantic alert colors meet WCAG AA (>= 4.5:1)', () {
      // Error
      final onErrorContrast = _contrastRatio(semantic.onError, semantic.error);
      expect(onErrorContrast, greaterThanOrEqualTo(4.5));
      final onErrorContainerContrast = _contrastRatio(
        semantic.onErrorContainer,
        semantic.errorContainer,
      );
      expect(onErrorContainerContrast, greaterThanOrEqualTo(4.5));

      // Warning
      final onWarningContainerContrast = _contrastRatio(
        semantic.onWarningContainer,
        semantic.warningContainer,
      );
      expect(onWarningContainerContrast, greaterThanOrEqualTo(4.5));

      // Success
      final onSuccessContrast = _contrastRatio(semantic.onSuccess, semantic.success);
      expect(onSuccessContrast, greaterThanOrEqualTo(4.5));
      final onSuccessContainerContrast = _contrastRatio(
        semantic.onSuccessContainer,
        semantic.successContainer,
      );
      expect(onSuccessContainerContrast, greaterThanOrEqualTo(4.5));
    });
  });

  group('WCAG AA Contrast Tests - Dark ColorScheme', () {
    final scheme = AppColors.darkColorScheme;
    final semantic = AppSemanticColors.dark;

    test('primary & container text contrast meets WCAG AA (>= 4.5:1)', () {
      final onPrimaryContrast = _contrastRatio(scheme.onPrimary, scheme.primary);
      expect(
        onPrimaryContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onPrimary on primary ($onPrimaryContrast) must be >= 4.5:1',
      );

      final onPrimaryContainerContrast = _contrastRatio(
        scheme.onPrimaryContainer,
        scheme.primaryContainer,
      );
      expect(
        onPrimaryContainerContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onPrimaryContainer on primaryContainer ($onPrimaryContainerContrast) must be >= 4.5:1',
      );
    });

    test('surface & background text contrast meets WCAG AA (>= 4.5:1)', () {
      final onSurfaceContrast = _contrastRatio(scheme.onSurface, scheme.surface);
      expect(
        onSurfaceContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on dark surface ($onSurfaceContrast) must be >= 4.5:1',
      );

      final onSurfaceOnBgContrast = _contrastRatio(
        scheme.onSurface,
        AppColors.midnight,
      );
      expect(
        onSurfaceOnBgContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on midnight ($onSurfaceOnBgContrast) must be >= 4.5:1',
      );

      final onSurfaceOnCardsContrast = _contrastRatio(
        scheme.onSurface,
        scheme.surfaceContainer, // Cards (navy)
      );
      expect(
        onSurfaceOnCardsContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'onSurface on cards ($onSurfaceOnCardsContrast) must be >= 4.5:1',
      );

      // Sky on navy cards for secondary labels
      final skyOnNavyContrast = _contrastRatio(AppColors.sky, AppColors.navy);
      expect(
        skyOnNavyContrast,
        greaterThanOrEqualTo(4.5),
        reason: 'sky on navy ($skyOnNavyContrast) must be >= 4.5:1',
      );
    });

    test('semantic alert colors meet WCAG AA (>= 4.5:1)', () {
      // Error
      final onErrorContrast = _contrastRatio(semantic.onError, semantic.error);
      expect(onErrorContrast, greaterThanOrEqualTo(4.5));
      final onErrorContainerContrast = _contrastRatio(
        semantic.onErrorContainer,
        semantic.errorContainer,
      );
      expect(onErrorContainerContrast, greaterThanOrEqualTo(4.5));

      // Warning
      final onWarningContrast = _contrastRatio(semantic.onWarning, semantic.warning);
      expect(onWarningContrast, greaterThanOrEqualTo(4.5));
      final onWarningContainerContrast = _contrastRatio(
        semantic.onWarningContainer,
        semantic.warningContainer,
      );
      expect(onWarningContainerContrast, greaterThanOrEqualTo(4.5));

      // Success
      final onSuccessContrast = _contrastRatio(semantic.onSuccess, semantic.success);
      expect(onSuccessContrast, greaterThanOrEqualTo(4.5));
      final onSuccessContainerContrast = _contrastRatio(
        semantic.onSuccessContainer,
        semantic.successContainer,
      );
      expect(onSuccessContainerContrast, greaterThanOrEqualTo(4.5));
    });
  });
}
