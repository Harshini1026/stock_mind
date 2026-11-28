import 'package:flutter/material.dart';

/// Semantic colors for status, alerts, and stock indicators tuned specifically
/// to look balanced and high-contrast against both light sky/blue and dark navy backgrounds.
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
  });

  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;

  /// High-contrast semantic palette tuned for Light mode
  static const AppSemanticColors light = AppSemanticColors(
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF410002),
    warning: Color(0xFFB45309), // Amber-700, 4.8:1 on white/amber-50
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF3C7), // Amber-100
    onWarningContainer: Color(0xFF451A03), // Amber-950, 11:1 on amber-100
    success: Color(0xFF15803D), // Emerald-700, 5.0:1 on white
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFDCFCE7), // Emerald-100
    onSuccessContainer: Color(0xFF14532D), // Emerald-900, 9.2:1 on emerald-100
    info: Color(0xFF1D4ED8), // Blue-700
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFDBEAFE),
    onInfoContainer: Color(0xFF1E3A8A),
  );

  /// High-contrast semantic palette tuned for Dark navy/midnight mode
  static const AppSemanticColors dark = AppSemanticColors(
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    warning: Color(0xFFFCD34D), // Amber-300, 12:1 on dark surfaces
    onWarning: Color(0xFF451A03),
    warningContainer: Color(0xFF78350F), // Amber-900
    onWarningContainer: Color(0xFFFEF3C7),
    success: Color(0xFF86EFAC), // Emerald-300, 11:1 on navy/midnight
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF166534), // Emerald-800
    onSuccessContainer: Color(0xFFDCFCE7),
    info: Color(0xFF93C5FD), // Blue-300
    onInfo: Color(0xFF172554),
    infoContainer: Color(0xFF1E3A8A),
    onInfoContainer: Color(0xFFDBEAFE),
  );

  @override
  AppSemanticColors copyWith({
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
  }) {
    return AppSemanticColors(
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      error: Color.lerp(error, other.error, t) ?? error,
      onError: Color.lerp(onError, other.onError, t) ?? onError,
      errorContainer: Color.lerp(errorContainer, other.errorContainer, t) ?? errorContainer,
      onErrorContainer: Color.lerp(onErrorContainer, other.onErrorContainer, t) ?? onErrorContainer,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t) ?? warningContainer,
      onWarningContainer: Color.lerp(onWarningContainer, other.onWarningContainer, t) ?? onWarningContainer,
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      successContainer: Color.lerp(successContainer, other.successContainer, t) ?? successContainer,
      onSuccessContainer: Color.lerp(onSuccessContainer, other.onSuccessContainer, t) ?? onSuccessContainer,
      info: Color.lerp(info, other.info, t) ?? info,
      onInfo: Color.lerp(onInfo, other.onInfo, t) ?? onInfo,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t) ?? infoContainer,
      onInfoContainer: Color.lerp(onInfoContainer, other.onInfoContainer, t) ?? onInfoContainer,
    );
  }
}

/// Convenience extension for reading semantic colors directly from BuildContext
extension SemanticColorsBuildContextX on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
