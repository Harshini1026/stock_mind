import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../domain/voice/speech_services.dart';

class TtsSpeechOutputService implements SpeechOutputService {
  final FlutterTts _flutterTts = FlutterTts();
  final StreamController<bool> _speakingController = StreamController<bool>.broadcast();
  bool _isSpeaking = false;
  bool _isInitialized = false;

  @override
  Stream<bool> get isSpeakingStream => _speakingController.stream;

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;

    _flutterTts.setStartHandler(() {
      _isSpeaking = true;
      _speakingController.add(true);
    });

    _flutterTts.setCompletionHandler(() {
      _isSpeaking = false;
      _speakingController.add(false);
    });

    _flutterTts.setCancelHandler(() {
      _isSpeaking = false;
      _speakingController.add(false);
    });

    _flutterTts.setErrorHandler((msg) {
      debugPrint('TTS Error: $msg');
      _isSpeaking = false;
      _speakingController.add(false);
    });

    await _flutterTts.awaitSynthCompletion(true);
    _isInitialized = true;
  }

  @override
  Future<List<String>> availableLanguages() async {
    await initialize();
    try {
      final langs = await _flutterTts.getLanguages;
      if (langs is List) {
        return langs.map((e) => e.toString()).toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error getting TTS languages: $e');
      return [];
    }
  }

  @override
  Future<void> speak(String text, {required String languageCode}) async {
    await initialize();
    try {
      // Configure speech parameters for clear, natural Tanglish playback
      await _flutterTts.setLanguage(languageCode);
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setVolume(1.0);

      _isSpeaking = true;
      _speakingController.add(true);
      await _flutterTts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
      _isSpeaking = false;
      _speakingController.add(false);
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      if (_isSpeaking) {
        _isSpeaking = false;
        _speakingController.add(false);
      }
    } catch (e) {
      debugPrint('TTS stop error: $e');
    }
  }

  void dispose() {
    _speakingController.close();
  }
}
