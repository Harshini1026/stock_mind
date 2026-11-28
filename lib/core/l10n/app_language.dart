import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// SharedPreferences key for persisting the active application language.
const String kAppLanguagePrefsKey = 'app_language_v1';

/// Supported application languages across StockMind.
///
/// - [english]: English UI & responses, en-IN voice input & TTS.
/// - [tamil]: Tamil script UI & colloquial spoken responses, ta-IN voice input & TTS.
/// - [tanglish]: Latin script UI (Tamil in English letters), en-IN voice input,
///   speaks Tamil script with ta-IN voice (falls back to en-IN if no Tamil voice).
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
  ),
  tanglish(
    displayName: 'Tanglish',
    inputLocaleId: 'en-IN',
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

  /// Backward-compatibility alias for previous VoiceLanguage.englishTanglish.
  static const AppLanguage englishTanglish = AppLanguage.tanglish;

  String get label => displayName;
  String get localeId => inputLocaleId;
  String get ttsCode => ttsLanguageCode;

  static AppLanguage fromString(String? value) {
    if (value == null) return AppLanguage.tanglish;
    final v = value.toLowerCase().trim();
    if (v == 'english') return AppLanguage.english;
    if (v == 'tamil') return AppLanguage.tamil;
    if (v == 'tanglish' || v == 'englishtanglish') return AppLanguage.tanglish;
    return AppLanguage.values.firstWhere(
      (lang) => lang.name.toLowerCase() == v,
      orElse: () => AppLanguage.tanglish,
    );
  }
}

/// Manages and persists global [AppLanguage] across app launches.
/// Default on first launch is explicitly [AppLanguage.tanglish].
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
      return AppLanguage.tanglish;
    }
    _loadFromPrefs();
    return AppLanguage.tanglish;
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      final saved = prefs.getString(kAppLanguagePrefsKey);
      if (saved != null) {
        state = AppLanguage.fromString(saved);
      }
    } catch (_) {
      state = AppLanguage.tanglish;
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
