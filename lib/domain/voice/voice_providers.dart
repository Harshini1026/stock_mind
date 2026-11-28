import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/ai/gemini_providers.dart';
import '../../data/repositories/providers.dart';
import '../../data/voice/stt_speech_input_service.dart';
import '../../data/voice/tts_speech_output_service.dart';
import '../../presentation/assistant/assistant_notifier.dart';
import '../assistant/engine/rule_based_assistant_engine.dart';
import '../services/domain_providers.dart';
import 'speech_services.dart';
import 'voice_models.dart';

final speechInputServiceProvider = Provider<SpeechInputService>((ref) {
  return SttSpeechInputService();
});

final speechOutputServiceProvider = Provider<SpeechOutputService>((ref) {
  return TtsSpeechOutputService();
});

final ruleBasedAssistantEngineProvider = Provider<RuleBasedAssistantEngine>((
  ref,
) {
  final productRepo = ref.watch(productRepositoryProvider);
  final salesRepo = ref.watch(salesRepositoryProvider);
  final expenseRepo = ref.watch(expenseRepositoryProvider);
  final analyticsService = ref.watch(analyticsServiceProvider);
  final reorderService = ref.watch(reorderServiceProvider);
  final suggestionsService = ref.watch(suggestionsServiceProvider);
  final draftRepo = ref.watch(purchaseDraftRepositoryProvider);
  final draftService = ref.watch(purchaseDraftServiceProvider);

  return RuleBasedAssistantEngine(
    productRepository: productRepo,
    salesRepository: salesRepo,
    expenseRepository: expenseRepo,
    analyticsService: analyticsService,
    reorderService: reorderService,
    suggestionsService: suggestionsService,
    purchaseDraftRepository: draftRepo,
    purchaseDraftService: draftService,
  );
});

final assistantEngineProvider = Provider<AssistantEngine>((ref) {
  return ref.watch(hybridAssistantEngineProvider);
});

final permissionRequesterProvider = Provider<PermissionRequester>((ref) {
  return () => Permission.microphone.request();
});

final appSettingsOpenerProvider = Provider<AppSettingsOpener>((ref) {
  return () => openAppSettings();
});

final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) {
  return null;
});

/// Flag to signal the Assistant tab to auto-start listening when navigated from Home screen mic
final autoStartVoiceOnAssistantTabProvider =
    NotifierProvider<AutoStartVoiceNotifier, bool>(() {
      return AutoStartVoiceNotifier();
    });

/// Optional configuration flag: auto-start listening when navigating from Home screen floating mic (default off)
final autoStartVoiceOnHomeMicTapProvider = Provider<bool>((ref) => false);

class AutoStartVoiceNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void trigger() => state = true;
  void consume() => state = false;
}

final assistantNotifierProvider =
    NotifierProvider<AssistantNotifier, AssistantState>(() {
      return AssistantNotifier();
    });
