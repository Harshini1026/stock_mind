import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key for persisting the active application language.
const String kAppLanguagePrefsKey = 'app_language_v2';

/// Supported application languages across StockMind.
///
/// - [english]: English UI & responses, en-IN voice input & TTS.
/// - [tamil]: Tamil script UI & colloquial spoken responses, ta-IN voice input & TTS.
enum AppLanguage {
  english(
    displayName: 'English',
    inputLocaleId: 'en-IN',
    ttsLocaleId: 'en-IN',
    ttsLanguageCode: 'en',
  ),
  tamil(
    displayName: 'தமிழ்',
    inputLocaleId: 'ta-IN',
    ttsLocaleId: 'ta-IN',
    ttsLanguageCode: 'ta',
  );

  final String displayName;
  final String inputLocaleId;
  final String ttsLocaleId;
  final String ttsLanguageCode;

  const AppLanguage({
    required this.displayName,
    required this.inputLocaleId,
    required this.ttsLocaleId,
    required this.ttsLanguageCode,
  });

  String get label => displayName;
  String get localeId => inputLocaleId;
  String get ttsCode => ttsLanguageCode;

  static AppLanguage fromString(String? value) {
    if (value == null) return AppLanguage.english;
    final v = value.toLowerCase().trim();
    if (v == 'tamil') return AppLanguage.tamil;
    return AppLanguage.english;
  }
}

/// Manages and persists global [AppLanguage] across app launches.
/// Default on first launch is explicitly [AppLanguage.english].
class AppLanguageNotifier extends Notifier<AppLanguage> {
  final SharedPreferences? _overridePrefs;

  AppLanguageNotifier([this._overridePrefs]);

  @override
  AppLanguage build() {
    if (_overridePrefs != null) {
      final saved = _overridePrefs.getString(kAppLanguagePrefsKey);
      if (saved != null) {
        return AppLanguage.fromString(saved);
      }
      return AppLanguage.english;
    }
    _loadFromPrefs();
    return AppLanguage.english;
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      final saved = prefs.getString(kAppLanguagePrefsKey);
      if (saved != null) {
        state = AppLanguage.fromString(saved);
      }
    } catch (_) {
      state = AppLanguage.english;
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    state = language;
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      await prefs.setString(kAppLanguagePrefsKey, language.name);
    } catch (_) {}
  }
}

/// Global provider for [AppLanguage].
final appLanguageProvider =
    NotifierProvider<AppLanguageNotifier, AppLanguage>(AppLanguageNotifier.new);
