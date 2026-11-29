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

/// Asset image paths used throughout the application.
/// Use with [AppImage] so missing assets gracefully fall back to a theme gradient.
class AppAssets {
  AppAssets._();

  static const String basePath = 'assets/images';

  static const String shopVoice = '$basePath/shop_voice.webp';
  static const String shopShelves = '$basePath/shop_shelves.webp';
  static const String shopGrowth = '$basePath/shop_growth.webp';
  static const String profileCover = '$basePath/profile_cover.webp';
}
