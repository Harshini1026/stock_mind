import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../domain/voice/speech_services.dart';

class SttSpeechInputService implements SpeechInputService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isInitialized = false;

  void Function(String)? _activeOnError;

  @override
  bool get isListening => _speech.isListening;

  @override
  Future<bool> initialize() async {
    if (_isInitialized) return true;
    try {
      _isInitialized = await _speech.initialize(
        onError: (val) {
          debugPrint('STT onError: ${val.errorMsg} (permanent: ${val.permanent})');
          _activeOnError?.call(val.errorMsg);
        },
        onStatus: (val) {
          debugPrint('STT onStatus: $val');
        },
      );
      return _isInitialized;
    } catch (e) {
      debugPrint('STT initialization error: $e');
      return false;
    }
  }

  @override
  Future<List<String>> availableLocales() async {
    final ready = await initialize();
    if (!ready) return [];
    try {
      final locales = await _speech.locales();
      return locales.map((l) => l.localeId).toList();
    } catch (e) {
      debugPrint('Failed to fetch locales: $e');
      return [];
    }
  }

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String text) onPartial,
    required void Function(String text) onFinal,
    required void Function(String error) onError,
    Duration? pauseFor,
  }) async {
    _activeOnError = onError;

    final ready = await initialize();
    if (!ready) {
      onError('Voice recognizer initialization failed');
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) {
          final words = result.recognizedWords;
          if (result.finalResult) {
            onFinal(words);
          } else {
            onPartial(words);
          }
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.confirmation,
          cancelOnError: true,
          pauseFor: pauseFor ?? const Duration(seconds: 3),
          localeId: localeId,
        ),
      );
    } catch (e) {
      onError('Start listening error: $e');
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _speech.stop();
    } catch (e) {
      debugPrint('STT stop error: $e');
    }
  }

  @override
  Future<void> cancel() async {
    try {
      await _speech.cancel();
    } catch (e) {
      debugPrint('STT cancel error: $e');
    }
  }
}
