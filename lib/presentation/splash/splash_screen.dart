import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_constants.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/theme/theme.dart';
import '../onboarding/first_launch_screen.dart';
import '../shell/app_shell.dart';

/// Splash screen shown on every app launch for ~1.5 seconds.
///
/// Features:
/// - Full-screen brand gradient from navy to deep blue using existing theme color tokens.
/// - Centered rounded storefront icon with a microphone badge.
/// - App name and localized tagline with a smooth fade-in.
/// - Flawless fade transition to [FirstLaunchScreen] or [AppShell] with zero white flash.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOutCubic,
    );
    _fadeController.forward();
    _scheduleNavigation();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _scheduleNavigation() async {
    final stopwatch = Stopwatch()..start();

    // Check onboarding status from SharedPreferences
    bool onboardingDone = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboardingDone = prefs.getBool(kOnboardingDonePrefsKey) ?? false;
    } catch (_) {
      onboardingDone = false;
    }

    // Ensure splash displays for about 1.5 seconds (1500 ms)
    final elapsedMs = stopwatch.elapsedMilliseconds;
    final remainingMs = 1500 - elapsedMs;
    if (remainingMs > 0) {
      await Future<void>.delayed(Duration(milliseconds: remainingMs));
    }

    if (!mounted) return;

    final targetScreen =
        onboardingDone ? const AppShell() : const FirstLaunchScreen();

    // Navigate with a seamless cross-fade transition to eliminate any white flash
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;

    // Gradient from navy to deep blue using existing theme color tokens
    final gradientColors = isDark
        ? [colors.surfaceContainer, colors.primaryContainer]
        : [colors.onPrimaryContainer, colors.primary];

    return Scaffold(
      backgroundColor: gradientColors.first,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: gradientColors,
            ),
          ),
          child: SafeArea(
            child: Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Storefront icon with mic badge
                      Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 104,
                            height: 104,
                            decoration: BoxDecoration(
                              color: colors.onPrimary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: colors.onPrimary.withValues(alpha: 0.28),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: colors.shadow.withValues(alpha: 0.25),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.storefront_rounded,
                              size: 54,
                              color: colors.onPrimary,
                            ),
                          ),
                          Positioned(
                            right: -4,
                            bottom: -4,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.onPrimary,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        colors.shadow.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.mic_rounded,
                                size: 18,
                                color: colors.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // App Name in high-contrast white
                      Text(
                        appName,
                        style: AppTextStyles.headlineLarge.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Short localized tagline
                      Text(
                        l10n.splashTagline,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.onPrimary.withValues(alpha: 0.88),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
