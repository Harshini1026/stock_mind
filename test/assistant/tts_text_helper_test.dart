import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/domain/assistant/engine/tts_text_helper.dart';

void main() {
  group('TtsTextHelper Tests', () {
    test('converts rupee symbol and commas into words', () {
      expect(
        TtsTextHelper.formatForSpeech('Innaiku sales ₹8,500.'),
        equals('Innaiku sales 8500 rupees.'),
      );
      expect(
        TtsTextHelper.formatForSpeech('Total: ₹1,50,000'),
        equals('Total: 150000 rupees'),
      );
    });

    test('handles rupees with decimal paise', () {
      expect(
        TtsTextHelper.formatForSpeech('Price: ₹150.50'),
        equals('Price: 150 rupees 50 paise'),
      );
      expect(
        TtsTextHelper.formatForSpeech('Total: ₹45.00'),
        equals('Total: 45 rupees'),
      );
    });

    test('replaces units and percent sign', () {
      expect(
        TtsTextHelper.formatForSpeech('Sugar 10 kg and 2 pkt milk'),
        equals('Sugar 10 kilo and 2 packet milk'),
      );
      expect(
        TtsTextHelper.formatForSpeech('Nethu vida 12% adhigam.'),
        equals('Nethu vida 12 percent adhigam.'),
      );
    });

    test('cleans markdown symbols from speech text', () {
      expect(
        TtsTextHelper.formatForSpeech('**Top seller**: Sugar - 10 kg'),
        equals('Top seller : Sugar 10 kilo'),
      );
    });
  });
}
