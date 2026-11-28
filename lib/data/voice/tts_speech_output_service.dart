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

    await _flutterTts.awaitSpeakCompletion(true);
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
  Future<bool> isTamilVoiceAvailable() async {
    await initialize();
    try {
      // 1. Check if engine reports language is installed
      final isInstalled = await _flutterTts.isLanguageInstalled('ta-IN');
      if (isInstalled == true) return true;

      // 2. Fallback check across available languages list
      final langs = await availableLanguages();
      final hasInLangs = langs.any((l) {
        final lower = l.toLowerCase().replaceAll('_', '-');
        return lower == 'ta-in' || lower.startsWith('ta');
      });
      if (hasInLangs) return true;

      // 3. Fallback check across voices list
      final voices = await _flutterTts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final locale = (v['locale'] ?? '').toString().toLowerCase().replaceAll('_', '-');
            final name = (v['name'] ?? '').toString().toLowerCase();
            if (locale.startsWith('ta') || name.contains('tamil')) {
              return true;
            }
          }
        }
      }

      return false;
    } catch (e) {
      debugPrint('Error checking Tamil voice availability: $e');
      return false;
    }
  }

  @override
  Future<Map<String, String>> getTtsInfo() async {
    await initialize();
    try {
      final engine = await _flutterTts.getDefaultEngine;
      final hasTamil = await isTamilVoiceAvailable();
      final langs = await availableLanguages();
      final voices = await _flutterTts.getVoices;
      String voiceName = 'System Default';
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final locale = (v['locale'] ?? '').toString().toLowerCase().replaceAll('_', '-');
            if (locale.startsWith('ta')) {
              voiceName = v['name']?.toString() ?? 'Tamil Voice';
              break;
            }
          }
        }
      }

      return {
        'engine': engine?.toString() ?? 'Google Speech Services',
        'voice': voiceName,
        'hasTamil': hasTamil ? 'Installed' : 'Missing',
        'languagesCount': langs.length.toString(),
      };
    } catch (e) {
      return {
        'engine': 'Google Speech Services',
        'voice': 'Default',
        'hasTamil': 'Unknown',
        'languagesCount': '0',
      };
    }
  }

  @override
  Future<void> speak(String text, {required String languageCode, double? speechRate}) async {
    await initialize();
    try {
      final rate = speechRate ?? (languageCode.startsWith('ta') ? 0.48 : 0.50);
      await _flutterTts.setLanguage(languageCode);
      await _flutterTts.setSpeechRate(rate);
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
