/// Configuration constants for Gemini AI integration.
class AiConfig {
  const AiConfig._();

  /// Current stable Flash model kept in one place.
  /// Defaults to 'gemini-1.5-flash' (or can be configured to 'gemini-2.0-flash').
  static const String geminiModel = 'gemini-1.5-flash';

  /// Timeout for Gemini REST requests (approx 4 seconds).
  static const Duration requestTimeout = Duration(seconds: 4);

  /// Maximum retries on transient network/5xx errors.
  static const int maxRetries = 1;

  /// Secure storage key for persisting user entered API key.
  static const String secureStorageApiKey = 'stockmind_gemini_api_key';

  /// SharedPreferences key for toggling Gemini on/off.
  static const String prefKeyGeminiEnabled = 'stockmind_gemini_enabled';

  /// Optional compile-time development key from `--dart-define=GEMINI_API_KEY=...`
  static const String envApiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
}
