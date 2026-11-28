import 'dart:async';
import 'voice_models.dart';

/// Interface for speech recognition (STT).
abstract class SpeechInputService {
  /// Initializes speech recognition engine.
  Future<bool> initialize();

  /// Returns available locales installed or supported on device (e.g. ['en-IN', 'ta-IN']).
  Future<List<String>> availableLocales();

  /// Starts listening to microphone.
  /// [onPartial] is called when a partial sentence is recognized.
  /// [onFinal] is called when recognition completes with final speech transcript.
  /// [onError] is called when recognition encounters an error.
  Future<void> startListening({
    required String localeId,
    required void Function(String text) onPartial,
    required void Function(String text) onFinal,
    required void Function(String error) onError,
    Duration? pauseFor,
  });

  /// Stops listening and returns final result.
  Future<void> stop();

  /// Cancels active listening session without result.
  Future<void> cancel();

  /// Returns whether speech recognizer is currently listening.
  bool get isListening;
}

/// Interface for text-to-speech (TTS).
abstract class SpeechOutputService {
  /// Initializes TTS engine.
  Future<void> initialize();

  /// Speaks [text] in specified language code (e.g. 'en-IN', 'ta-IN').
  Future<void> speak(String text, {required String languageCode, double? speechRate});

  /// Stops current speech output (supports barge-in).
  Future<void> stop();

  /// Stream of speaking state changes (true = speaking, false = completed/idle).
  Stream<bool> get isSpeakingStream;

  /// Returns available voices / language codes on device.
  Future<List<String>> availableLanguages();

  /// Checks if Tamil TTS voice is available on device.
  Future<bool> isTamilVoiceAvailable() async {
    final langs = await availableLanguages();
    return langs.any((l) =>
        l.toLowerCase().startsWith('ta') ||
        l.toLowerCase().contains('tamil'));
  }

  /// Returns metadata about active TTS engine and voices.
  Future<Map<String, String>> getTtsInfo() async => {
        'engine': 'System Default',
        'voice': 'Standard',
      };
}

/// Interface for assistant intelligence engine.
abstract class AssistantEngine {
  Future<AssistantReply> handle(String text, {required VoiceLanguage language});
}

/// Default placeholder engine for Phase 4.
class EchoAssistantEngine implements AssistantEngine {
  const EchoAssistantEngine();

  @override
  Future<AssistantReply> handle(String text, {required VoiceLanguage language}) async {
    final cleanText = text.trim();
    final reply = 'Neenga sonnadhu: $cleanText. Purinjukala, marupadiyum sollunga.';

    return AssistantReply(
      text: reply,
      spokenText: reply,
      suggestedChips: const [
        'Innaiku evlo sales aachu?',
        'Endha products low stock-la irukku?',
        'Enna products order pannanum?',
        '10 sugar packets sell aayiduchu',
      ],
    );
  }
}
