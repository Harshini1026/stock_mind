import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/ai_config.dart';
import '../../data/repositories/providers.dart';
import '../../domain/assistant/engine/hybrid_assistant_engine.dart';
import '../../domain/voice/speech_services.dart';
import '../../domain/voice/voice_providers.dart';
import 'gemini_client.dart';

/// Flutter Secure Storage provider
final secureStorageProvider = Provider<FlutterSecureStorage>((ref) {
  return const FlutterSecureStorage();
});

/// Gemini Client provider
final geminiClientProvider = Provider<GeminiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return HttpGeminiClient(
    getApiKey: () async {
      final storedKey = await storage.read(key: AiConfig.secureStorageApiKey);
      if (storedKey != null && storedKey.isNotEmpty) {
        return storedKey;
      }
      return AiConfig.envApiKey.isNotEmpty ? AiConfig.envApiKey : null;
    },
  );
});

/// State provider for whether Gemini AI is enabled
final geminiEnabledProvider = NotifierProvider<GeminiEnabledNotifier, bool>(() {
  return GeminiEnabledNotifier();
});

class GeminiEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    // Default to true if key is present or dev key exists, else read SharedPreferences
    final prefs = ref.watch(sharedPreferencesProvider);
    if (prefs != null) {
      return prefs.getBool(AiConfig.prefKeyGeminiEnabled) ?? false;
    }
    return false;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
    await prefs.setBool(AiConfig.prefKeyGeminiEnabled, enabled);
  }
}

/// Hybrid Engine provider wrapping RuleBasedAssistantEngine
final hybridAssistantEngineProvider = Provider<AssistantEngine>((ref) {
  final ruleEngine = ref.watch(ruleBasedAssistantEngineProvider);
  final client = ref.watch(geminiClientProvider);
  final productRepo = ref.watch(productRepositoryProvider);
  final storage = ref.watch(secureStorageProvider);

  return HybridAssistantEngine(
    ruleEngine: ruleEngine,
    geminiClient: client,
    productRepository: productRepo,
    isGeminiEnabled: () async => ref.read(geminiEnabledProvider),
    getApiKey: () async {
      final key = await storage.read(key: AiConfig.secureStorageApiKey);
      if (key != null && key.isNotEmpty) return key;
      return AiConfig.envApiKey.isNotEmpty ? AiConfig.envApiKey : null;
    },
  );
});
