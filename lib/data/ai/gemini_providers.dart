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
    getModelName: () async => ref.read(geminiModelProvider),
  );
});

/// State provider for Gemini model name (default: gemini-2.5-flash)
final geminiModelProvider = NotifierProvider<GeminiModelNotifier, String>(() {
  return GeminiModelNotifier();
});

class GeminiModelNotifier extends Notifier<String> {
  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs?.getString(AiConfig.prefKeyGeminiModel) ?? AiConfig.geminiModel;
  }

  Future<void> setModel(String model) async {
    final clean = model.trim().isEmpty ? AiConfig.geminiModel : model.trim();
    state = clean;
    final prefs =
        ref.read(sharedPreferencesProvider) ?? await SharedPreferences.getInstance();
    await prefs.setString(AiConfig.prefKeyGeminiModel, clean);
  }
}

/// Typed AI status representation for UI indicator chip.
enum AiStatusKind { on, off, error }

class AiStatus {
  final AiStatusKind kind;
  final String? errorReason;

  const AiStatus.on()
      : kind = AiStatusKind.on,
        errorReason = null;

  const AiStatus.off([this.errorReason = 'toggle off'])
      : kind = AiStatusKind.off;

  const AiStatus.error(this.errorReason)
      : kind = AiStatusKind.error;

  String get label {
    switch (kind) {
      case AiStatusKind.on:
        return 'AI on';
      case AiStatusKind.off:
        return 'AI off';
      case AiStatusKind.error:
        return 'AI error: ${errorReason ?? 'unknown'}';
    }
  }
}

/// State notifier tracking live AI status.
class AiStatusNotifier extends Notifier<AiStatus> {
  @override
  AiStatus build() {
    final enabled = ref.watch(geminiEnabledProvider);
    if (!enabled) {
      return const AiStatus.off('toggle off');
    }
    return const AiStatus.on();
  }

  void setStatus(AiStatus status) {
    state = status;
  }

  void reportError(String reason) {
    state = AiStatus.error(reason);
  }

  void reportSuccess() {
    final enabled = ref.read(geminiEnabledProvider);
    state = enabled ? const AiStatus.on() : const AiStatus.off('toggle off');
  }
}

final aiStatusProvider = NotifierProvider<AiStatusNotifier, AiStatus>(() {
  return AiStatusNotifier();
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
