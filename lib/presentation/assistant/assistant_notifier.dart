import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/assistant/engine/tts_text_helper.dart';
import '../../domain/voice/speech_services.dart';
import '../../domain/voice/voice_models.dart';
import '../../domain/voice/voice_providers.dart';

const String _prefKeyLanguage = kAppLanguagePrefsKey;
const String _prefKeyMuted = 'stockmind_voice_muted';
const String _prefKeyTtsLanguage = 'stockmind_tts_language';

typedef PermissionRequester = Future<PermissionStatus> Function();
typedef AppSettingsOpener = Future<bool> Function();

class AssistantNotifier extends Notifier<AssistantState> {
  late SpeechInputService _speechInput;
  late SpeechOutputService _speechOutput;
  late AssistantEngine _engine;
  late PermissionRequester _permissionRequester;
  late AppSettingsOpener _appSettingsOpener;
  SharedPreferences? _prefs;

  StreamSubscription<bool>? _speakingSub;
  bool _isDisposed = false;

  @override
  AssistantState build() {
    _speechInput = ref.read(speechInputServiceProvider);
    _speechOutput = ref.read(speechOutputServiceProvider);
    _engine = ref.read(assistantEngineProvider);
    _permissionRequester = ref.read(permissionRequesterProvider);
    _appSettingsOpener = ref.read(appSettingsOpenerProvider);
    _prefs = ref.read(sharedPreferencesProvider);

    final initialLang = ref.watch(appLanguageProvider);

    ref.onDispose(() {
      _isDisposed = true;
      _speakingSub?.cancel();
    });

    _listenToSpeakingState();
    Future.microtask(_loadPreferences);

    return AssistantState(
      currentLanguage: initialLang,
      outputLanguageCode: initialLang.ttsLocaleId,
    );
  }

  void _listenToSpeakingState() {
    _speakingSub?.cancel();
    _speakingSub = _speechOutput.isSpeakingStream.listen((isSpeaking) {
      if (_isDisposed) return;
      if (!isSpeaking && state.status == AssistantStatus.speaking) {
        state = state.copyWith(status: AssistantStatus.idle);

        // Auto-listen after questions if enabled
        if (state.autoListenAfterQuestions && state.messages.isNotEmpty) {
          final last = state.messages.last;
          if (last.role == MessageRole.assistant &&
              (last.kind == ReplyKind.confirmation ||
                  last.kind == ReplyKind.clarification)) {
            startListening();
          }
        }
      }
    });
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_prefKeyLanguage);
      final savedMuted = prefs.getBool(_prefKeyMuted) ?? false;
      final lang = AppLanguage.fromString(savedLang);
      final savedTtsLang =
          prefs.getString(_prefKeyTtsLanguage) ?? lang.ttsLocaleId;

      state = state.copyWith(
        currentLanguage: lang,
        isMuted: savedMuted,
        outputLanguageCode: savedTtsLang,
      );

      await validateLocales();
    } catch (e) {
      debugPrint('Error loading voice preferences: $e');
    }
  }

  /// Checks if the selected input and output locales are available on the device.
  /// Enforces a 3-second timeout so slow/unresponsive platform channels never block.
  Future<void> validateLocales() async {
    if (_isDisposed) return;
    try {
      final inputLocales = await _speechInput.availableLocales().timeout(
        const Duration(seconds: 3),
        onTimeout: () => <String>[],
      );
      final targetInput = state.currentLanguage.inputLocaleId;

      String? localeWarn;
      if (inputLocales.isNotEmpty) {
        final hasExact = inputLocales.any(
          (l) => l.toLowerCase() == targetInput.toLowerCase(),
        );
        final hasClose = inputLocales.any(
          (l) =>
              l.toLowerCase().replaceAll('-', '_') ==
                  targetInput.toLowerCase().replaceAll('-', '_') ||
              l.toLowerCase().startsWith(state.currentLanguage.ttsLanguageCode),
        );

        if (!hasExact && !hasClose) {
          localeWarn = state.currentLanguage == AppLanguage.tamil
              ? 'தமிழ் குரல் அடையாளம் இந்த சாதனத்தில் கிடைக்கவில்லை. இயல்புநிலை பயன்படுத்தப்படும்.'
              : '${state.currentLanguage.displayName} recognizer is not available on this device. Fallback will be used.';
        }
      }

      final ttsLangs = await _speechOutput.availableLanguages().timeout(
        const Duration(seconds: 3),
        onTimeout: () => <String>[],
      );
      final hasTamilVoice = await _speechOutput.isTamilVoiceAvailable().timeout(
        const Duration(seconds: 3),
        onTimeout: () => true,
      );
      final targetTts = state.outputLanguageCode;
      String? ttsWarn;
      String effectiveTts = targetTts;

      if (ttsLangs.isNotEmpty) {
        final hasTts = ttsLangs.any(
          (l) =>
              l.toLowerCase() == targetTts.toLowerCase() ||
              l.toLowerCase().replaceAll('_', '-') ==
                  targetTts.toLowerCase().replaceAll('_', '-'),
        );

        if (!hasTts) {
          effectiveTts = 'en-IN';
          ttsWarn = state.currentLanguage == AppLanguage.tamil
              ? 'தேர்ந்தெடுக்கப்பட்ட குரல் கிடைக்கவில்லை. ஆங்கிலம் (en-IN) பயன்படுத்தப்படும்.'
              : 'Selected voice ($targetTts) is not available. English (en-IN) fallback will be used.';
        }
      }

      String? tamilBanner;
      if (state.currentLanguage == AppLanguage.tamil && !hasTamilVoice) {
        tamilBanner =
            'Tamil voice not installed. Please install it in TTS Settings.';
      }

      if (_isDisposed) return;
      state = state.copyWith(
        localeWarning: localeWarn,
        clearLocaleWarning: localeWarn == null,
        ttsWarning: ttsWarn,
        clearTtsWarning: ttsWarn == null,
        outputLanguageCode: effectiveTts,
        hasTamilVoice: hasTamilVoice,
        tamilVoiceBanner: tamilBanner,
        clearTamilVoiceBanner: tamilBanner == null,
      );
    } catch (e) {
      debugPrint('Error validating locales: $e');
    }
  }

  /// Changes voice input language and persists it.
  Future<void> setLanguage(AppLanguage language) async {
    state = state.copyWith(
      currentLanguage: language,
      outputLanguageCode: language.ttsLocaleId,
    );
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyLanguage, language.name);
    } catch (_) {}
    try {
      ref.read(appLanguageProvider.notifier).setLanguage(language);
    } catch (_) {}
    await validateLocales();
  }

  /// Sets speech output language ('en-IN' or 'ta-IN').
  Future<void> setOutputLanguage(String ttsLanguageCode) async {
    state = state.copyWith(outputLanguageCode: ttsLanguageCode);
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyTtsLanguage, ttsLanguageCode);
    } catch (_) {}
    await validateLocales();
  }

  /// Toggles mute state.
  Future<void> toggleMute() async {
    final newMuted = !state.isMuted;
    state = state.copyWith(isMuted: newMuted);

    if (newMuted && state.status == AssistantStatus.speaking) {
      await _speechOutput.stop();
      state = state.copyWith(status: AssistantStatus.idle);
    }

    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setBool(_prefKeyMuted, newMuted);
    } catch (_) {}
  }

  /// Toggles auto-listening after question.
  void toggleAutoListen() {
    state = state.copyWith(
      autoListenAfterQuestions: !state.autoListenAfterQuestions,
    );
  }

  /// Central mic button tap handler.
  Future<void> tapMic() async {
    // 1. Barge-in: If assistant is speaking, stop speech first and transition to listening
    if (state.status == AssistantStatus.speaking) {
      await _speechOutput.stop();
      state = state.copyWith(status: AssistantStatus.idle);
      await startListening();
      return;
    }

    // 2. If already listening, stop listening manually
    if (state.status == AssistantStatus.listening) {
      await stopListening();
      return;
    }

    // 3. If idle or error, check permission and start listening
    await startListening();
  }

  /// Starts listening to microphone with permissions check.
  Future<void> startListening() async {
    // Stop any ongoing speech
    await _speechOutput.stop();

    // Check permission
    final status = await _permissionRequester();

    if (status == PermissionStatus.permanentlyDenied) {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.permissionPermanentlyDenied,
        errorMessage: state.currentLanguage == AppLanguage.tamil
            ? 'மைக் அனுமதி முடக்கப்பட்டுள்ளது. அமைப்புகளில் அனுமதிக்கவும்.'
            : 'Microphone permission is disabled. Please allow in Settings.',
      );
      return;
    }

    if (status != PermissionStatus.granted) {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.permissionDenied,
        errorMessage:
            'Microphone permission theva. Voice-la pesa permission allow pannunga.',
      );
      return;
    }

    // Initialize speech input if needed
    final initialized = await _speechInput.initialize();
    if (!initialized) {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.recognizerUnavailable,
        errorMessage: 'Voice recognition indha device-la support aagala.',
      );
      return;
    }

    state = state.copyWith(
      status: AssistantStatus.listening,
      currentPartialTranscript: '',
      clearError: true,
    );

    // Pick best matching locale
    final localeId = await _resolveInputLocale(state.currentLanguage);

    try {
      await _speechInput.startListening(
        localeId: localeId,
        pauseFor: const Duration(seconds: 3),
        onPartial: (partialText) {
          if (state.status == AssistantStatus.listening) {
            state = state.copyWith(currentPartialTranscript: partialText);
          }
        },
        onFinal: (finalText) {
          final trimmed = finalText.trim();
          if (trimmed.isEmpty) {
            state = state.copyWith(
              status: AssistantStatus.error,
              errorReason: AssistantErrorReason.noSpeech,
              errorMessage: 'Onnum kekkala. Marubadiyum mic thottu pesunga.',
            );
          } else {
            processUserQuery(trimmed);
          }
        },
        onError: (err) {
          state = state.copyWith(
            status: AssistantStatus.error,
            errorReason: AssistantErrorReason.other,
            errorMessage: state.currentLanguage == AppLanguage.tamil
                ? 'கேட்பதில் பிழை ஏற்பட்டது: $err. மீண்டும் முயற்சிக்கவும்.'
                : 'Listening error: $err. Please try again.',
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.other,
        errorMessage: state.currentLanguage == AppLanguage.tamil
            ? 'மைக்கை இயக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.'
            : 'Could not open microphone. Please try again.',
      );
    }
  }

  Future<String> _resolveInputLocale(AppLanguage lang) async {
    final locales = await _speechInput.availableLocales();
    final target = lang.inputLocaleId;

    if (locales.isEmpty) return target;

    // Exact match
    for (final l in locales) {
      if (l.toLowerCase() == target.toLowerCase()) return l;
    }

    // Underscore vs hyphen match (e.g. en_IN vs en-IN)
    for (final l in locales) {
      if (l.toLowerCase().replaceAll('-', '_') ==
          target.toLowerCase().replaceAll('-', '_')) {
        return l;
      }
    }

    // Prefix match
    for (final l in locales) {
      if (l.toLowerCase().startsWith(lang.ttsLanguageCode)) return l;
    }

    return locales.first;
  }

  /// Stops speech listening manually.
  Future<void> stopListening() async {
    await _speechInput.stop();
    final transcript = state.currentPartialTranscript.trim();
    if (transcript.isNotEmpty) {
      await processUserQuery(transcript);
    } else {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.noSpeech,
        errorMessage: 'Onnum kekkala. Marubadiyum mic thottu pesunga.',
      );
    }
  }

  /// Cancels listening and restores idle state.
  Future<void> cancelListening() async {
    await _speechInput.cancel();
    state = state.copyWith(
      status: AssistantStatus.idle,
      currentPartialTranscript: '',
      clearError: true,
    );
  }

  /// Processes text through the unified Assistant pipeline (voice or typed).
  Future<void> processUserQuery(String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;

    // Add user message
    final userMsg = ChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      role: MessageRole.user,
      text: cleanText,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      status: AssistantStatus.processing,
      currentPartialTranscript: '',
      clearError: true,
      messages: [...state.messages, userMsg],
    );

    try {
      final reply = await _engine.handle(
        cleanText,
        language: state.currentLanguage,
      );

      final assistantMsg = ChatMessage(
        id: (DateTime.now().microsecondsSinceEpoch + 1).toString(),
        role: MessageRole.assistant,
        text: reply.text,
        createdAt: DateTime.now(),
        kind: reply.kind,
        actionButtons: reply.actionButtons,
        parseTrace: reply.parseTrace,
        isAiGenerated: reply.isAiGenerated,
        aiBadgeText: reply.aiBadgeText,
        localizedText: reply.localizedText,
        language: state.currentLanguage,
      );

      final updatedMessages = [...state.messages, assistantMsg];
      final newChips = reply.suggestedChips.isNotEmpty
          ? reply.suggestedChips
          : state.suggestedChips;

      if (!state.isMuted) {
        final hasTamil = state.hasTamilVoice;
        final targetText = (reply.localizedText != null)
            ? reply.localizedText!.forSpeech(
                state.currentLanguage,
                hasTamilVoice: hasTamil,
              )
            : reply.spokenText;

        final isTamilOutput =
            (state.currentLanguage == AppLanguage.tamil && hasTamil);
        final targetLocale = isTamilOutput ? 'ta-IN' : 'en-IN';
        final speechRate = isTamilOutput ? 0.48 : 0.50;

        state = state.copyWith(
          status: AssistantStatus.speaking,
          messages: updatedMessages,
          suggestedChips: newChips,
          lastSpokenReply: targetText,
          pendingNavigation: reply.navigationEvent,
        );

        await _speechOutput.speak(
          targetText,
          languageCode: targetLocale,
          speechRate: speechRate,
        );
      } else {
        final hasTamil = state.hasTamilVoice;
        final targetText = (reply.localizedText != null)
            ? reply.localizedText!.forSpeech(
                state.currentLanguage,
                hasTamilVoice: hasTamil,
              )
            : reply.spokenText;

        state = state.copyWith(
          status: AssistantStatus.idle,
          messages: updatedMessages,
          suggestedChips: newChips,
          lastSpokenReply: targetText,
          pendingNavigation: reply.navigationEvent,
        );
      }
    } catch (e) {
      state = state.copyWith(
        status: AssistantStatus.error,
        errorReason: AssistantErrorReason.other,
        errorMessage: state.currentLanguage == AppLanguage.tamil
            ? 'பதில் உருவாக்க முடியவில்லை: $e'
            : 'Could not generate reply: $e',
      );
    }
  }

  /// Replays the last assistant answer via TTS.
  Future<void> replayLastAnswer() async {
    final lastText = state.lastSpokenReply;
    if (lastText == null || lastText.trim().isEmpty) return;

    await _speechOutput.stop();

    if (!state.isMuted) {
      final isTamilOutput =
          (state.currentLanguage == AppLanguage.tamil && state.hasTamilVoice);
      final targetLocale = isTamilOutput ? 'ta-IN' : 'en-IN';
      final speechRate = isTamilOutput ? 0.48 : 0.50;

      state = state.copyWith(
        status: AssistantStatus.speaking,
        clearError: true,
      );

      await _speechOutput.speak(
        lastText,
        languageCode: targetLocale,
        speechRate: speechRate,
      );
    }
  }

  /// Runs voice test for the specified language using a sample sentence.
  Future<void> runVoiceTest(AppLanguage language) async {
    await _speechOutput.stop();

    final targetText = switch (language) {
      AppLanguage.english => TtsTextHelper.formatForSpeech(
        'StockMind business assistant is ready. Today sales 8500 rupees.',
        AppLanguage.english,
      ),
      AppLanguage.tamil => TtsTextHelper.formatForSpeech(
        'StockMind வியாபார உதவியாளர் தயார். இன்னிக்கு ₹8500 விற்பனை நடந்திருக்கு.',
        AppLanguage.tamil,
      ),
    };

    final isTamilOutput =
        (language == AppLanguage.tamil && state.hasTamilVoice);
    final targetLocale = isTamilOutput ? 'ta-IN' : 'en-IN';
    final speechRate = isTamilOutput ? 0.48 : 0.50;

    state = state.copyWith(
      status: AssistantStatus.speaking,
      clearError: true,
      lastSpokenReply: targetText,
    );

    await _speechOutput.speak(
      targetText,
      languageCode: targetLocale,
      speechRate: speechRate,
    );
  }

  /// Fetches diagnostic info about TTS engine and available voices.
  Future<Map<String, String>> getTtsInfo() async {
    return _speechOutput.getTtsInfo();
  }

  /// Opens application settings when permission was permanently denied.
  Future<void> openAppSettingsAction() async {
    await _appSettingsOpener();
  }

  /// Clears chat history.
  void clearChat() {
    state = state.copyWith(
      messages: const [],
      clearError: true,
      currentPartialTranscript: '',
    );
  }

  /// Consumes and clears pending navigation event.
  void consumePendingNavigation() {
    state = state.copyWith(clearPendingNavigation: true);
  }
}
