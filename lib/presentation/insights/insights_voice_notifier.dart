import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/assistant/engine/tts_text_helper.dart';
import '../../domain/voice/speech_services.dart';
import '../../domain/voice/voice_models.dart';
import '../../domain/voice/voice_providers.dart';

class InsightsVoiceState {
  final String? activeCardId;
  final bool isSpeaking;
  final bool isMuted;

  const InsightsVoiceState({
    this.activeCardId,
    this.isSpeaking = false,
    this.isMuted = false,
  });

  InsightsVoiceState copyWith({
    String? activeCardId,
    bool clearActiveCard = false,
    bool? isSpeaking,
    bool? isMuted,
  }) {
    return InsightsVoiceState(
      activeCardId: clearActiveCard ? null : (activeCardId ?? this.activeCardId),
      isSpeaking: isSpeaking ?? this.isSpeaking,
      isMuted: isMuted ?? this.isMuted,
    );
  }
}

class InsightsVoiceNotifier extends Notifier<InsightsVoiceState> {
  late SpeechOutputService _speechOutput;
  StreamSubscription<bool>? _sub;
  bool _isDisposed = false;

  @override
  InsightsVoiceState build() {
    _speechOutput = ref.read(speechOutputServiceProvider);
    final isMuted = ref.watch(assistantNotifierProvider.select((s) => s.isMuted));

    _sub?.cancel();
    _sub = _speechOutput.isSpeakingStream.listen((speaking) {
      if (_isDisposed) return;
      if (!speaking && state.isSpeaking) {
        state = state.copyWith(isSpeaking: false, clearActiveCard: true);
      }
    });

    ref.onDispose(() {
      _isDisposed = true;
      _sub?.cancel();
    });

    return InsightsVoiceState(isMuted: isMuted);
  }

  /// Speaks a single card's explanation.
  /// Accepts either [LocalizedText] or [String].
  /// Stops current speech first. If already speaking this card, cancels speech.
  Future<void> speakCard(String cardId, dynamic text) async {
    if (state.isSpeaking && state.activeCardId == cardId) {
      await stop();
      return;
    }

    await _speechOutput.stop();

    final isMuted = ref.read(assistantNotifierProvider.select((s) => s.isMuted));
    if (isMuted) {
      state = state.copyWith(isMuted: true);
      return;
    }

    final assistantState = ref.read(assistantNotifierProvider);
    final lang = assistantState.currentLanguage;
    final hasTamilVoice = assistantState.hasTamilVoice;

    String rawText;
    if (text is LocalizedText) {
      rawText = text.forSpeech(lang, hasTamilVoice: hasTamilVoice);
    } else {
      rawText = text.toString();
    }

    final speechText = TtsTextHelper.formatForSpeech(rawText, lang);
    if (speechText.isEmpty) return;

    state = state.copyWith(
      activeCardId: cardId,
      isSpeaking: true,
      isMuted: false,
    );

    final isTamil = (lang == AppLanguage.tamil && hasTamilVoice) ||
        (lang == AppLanguage.tanglish && hasTamilVoice);
    final targetLocale = isTamil ? 'ta-IN' : 'en-IN';
    final rate = isTamil ? 0.48 : 0.50;

    await _speechOutput.speak(
      speechText,
      languageCode: targetLocale,
      speechRate: rate,
    );
  }

  /// Speaks a sequence of texts or LocalizedTexts for 'Explain all'.
  Future<void> speakEverything(List<dynamic> items) async {
    const cardId = 'explain_everything';
    if (state.isSpeaking && state.activeCardId == cardId) {
      await stop();
      return;
    }

    await _speechOutput.stop();

    final isMuted = ref.read(assistantNotifierProvider.select((s) => s.isMuted));
    if (isMuted) {
      state = state.copyWith(isMuted: true);
      return;
    }

    final assistantState = ref.read(assistantNotifierProvider);
    final lang = assistantState.currentLanguage;
    final hasTamilVoice = assistantState.hasTamilVoice;

    final combined = items
        .map((item) {
          if (item is LocalizedText) {
            return item.forSpeech(lang, hasTamilVoice: hasTamilVoice);
          }
          return item.toString();
        })
        .where((t) => t.trim().isNotEmpty)
        .map((t) => TtsTextHelper.formatForSpeech(t, lang))
        .join('. ');

    if (combined.isEmpty) return;

    state = state.copyWith(
      activeCardId: cardId,
      isSpeaking: true,
      isMuted: false,
    );

    final isTamil = (lang == AppLanguage.tamil && hasTamilVoice) ||
        (lang == AppLanguage.tanglish && hasTamilVoice);
    final targetLocale = isTamil ? 'ta-IN' : 'en-IN';
    final rate = isTamil ? 0.48 : 0.50;

    await _speechOutput.speak(
      combined,
      languageCode: targetLocale,
      speechRate: rate,
    );
  }

  /// Stops speech immediately.
  Future<void> stop() async {
    await _speechOutput.stop();
    state = state.copyWith(isSpeaking: false, clearActiveCard: true);
  }
}

final insightsVoiceNotifierProvider =
    NotifierProvider<InsightsVoiceNotifier, InsightsVoiceState>(() {
  return InsightsVoiceNotifier();
});
