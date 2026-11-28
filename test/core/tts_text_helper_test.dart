import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/l10n/app_language.dart';
import 'package:stock_mind/domain/assistant/engine/tts_text_helper.dart';

void main() {
  group('TtsTextHelper Multilingual Speech Sanitizer Tests', () {
    test('1. English TTS formatting converts ₹ to rupees and % to percent', () {
      final input = 'Today sales: ₹8,500 with 15% increase. Stock: 10 kg rice.';
      final speech = TtsTextHelper.formatForSpeech(input, AppLanguage.english);

      expect(speech, contains('8500 rupees'));
      expect(speech, contains('15 percent'));
      expect(speech, contains('10 kilo rice'));
      expect(speech.contains('₹'), isFalse);
      expect(speech.contains('%'), isFalse);
      expect(speech.contains(','), isFalse);
    });

    test('2. English TTS handles decimal paise correctly', () {
      final input = 'Total: ₹1,250.50';
      final speech = TtsTextHelper.formatForSpeech(input, AppLanguage.english);

      expect(speech, contains('1250 rupees 50 paise'));
    });

    test('3. Tamil TTS formatting converts ₹ to ரூபாய் and % to சதவீதம்', () {
      final input = 'இன்னிக்கு ₹8,500 விற்பனை. நேத்தை விட 15% அதிகம்.';
      final speech = TtsTextHelper.formatForSpeech(input, AppLanguage.tamil);

      expect(speech, contains('8500 ரூபாய்'));
      expect(speech, contains('15 சதவீதம்'));
      expect(speech, contains('8500'));
      expect(speech, contains('15'));
      expect(speech.contains('₹'), isFalse);
      expect(speech.contains('%'), isFalse);
      expect(speech.contains(','), isFalse);
    });

    test('4. Tanglish TTS preserves Western digits and expands symbols', () {
      final input = 'Innaiku sales ₹8,500. Nethu vida 15% adhigam.';
      final speech = TtsTextHelper.formatForSpeech(input, AppLanguage.tanglish);

      expect(speech, contains('8500 ரூபாய்'));
      expect(speech, contains('15 சதவீதம்'));
      expect(speech, contains('8500'));
      expect(speech, contains('15'));
      expect(speech.contains('₹'), isFalse);
      expect(speech.contains('%'), isFalse);
    });

    test('5. Strips UI markdown, bullets, and excessive spaces', () {
      final input = '• **Sugar**: 10 packets\n• _Rice_: 20 kg #urgent';
      final speechEn = TtsTextHelper.formatForSpeech(input, AppLanguage.english);

      expect(speechEn.contains('*'), isFalse);
      expect(speechEn.contains('_'), isFalse);
      expect(speechEn.contains('#'), isFalse);
      expect(speechEn.contains('•'), isFalse);
      expect(speechEn, contains('Sugar: 10 packet'));
      expect(speechEn, contains('Rice: 20 kilo urgent'));
    });
  });
}
