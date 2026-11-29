/// Application-wide constants for StockMind.
library;

/// The primary name of the application, defined centrally so it can be renamed in one place.
const String appName = 'StockMind';

/// SharedPreferences key indicating onboarding has been completed.
const String kOnboardingDonePrefsKey = 'onboarding_done_v1';

/// Application metadata and shared defaults
class AppConstants {
  AppConstants._();

  static const String name = appName;
  static const String version = '1.0.0';
  static const String tagline = 'Voice-First AI Business Partner for Grocery Stores';
}
