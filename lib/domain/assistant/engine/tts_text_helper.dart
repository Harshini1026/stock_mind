import '../../../core/l10n/app_language.dart';

/// Helper to transform display text into phonetic, TTS-friendly speech text.
/// Converts currency symbols to words, expands grocery abbreviations, and strips symbols.
class TtsTextHelper {
  const TtsTextHelper._();

  /// Converts text with ₹, numbers, and abbreviations to smooth speech-friendly text
  /// tailored for the target language.
  ///
  /// - English: "8500 rupees", "81 percent".
  /// - Tamil / Tanglish: "8500 ரூபாய்", "81 சதவீதம்".
  /// - Keeps Western digits 0-9 so TTS engines parse them cleanly.
  static String formatForSpeech(String text, [AppLanguage language = AppLanguage.tanglish]) {
    if (text.isEmpty) return '';

    String res = text;

    final isEnglish = language == AppLanguage.english;
    final rupeeWord = isEnglish ? 'rupees' : 'ரூபாய்';
    final paiseWord = isEnglish ? 'paise' : 'பைசா';
    final percentWord = isEnglish ? 'percent' : 'சதவீதம்';

    // 1. Currency formatting:
    // ₹8,500.50 -> 8500 rupees 50 paise (or 8500 ரூபாய் 50 பைசா)
    // ₹8,500 -> 8500 rupees (or 8500 ரூபாய்)
    res = res.replaceAllMapped(RegExp(r'₹\s*(\d[\d,]*)(?:\.(\d+))?'), (match) {
      final whole = match.group(1)!.replaceAll(',', '');
      final decimal = match.group(2);
      if (decimal != null && int.tryParse(decimal) != null && int.parse(decimal) > 0) {
        return '$whole $rupeeWord $decimal $paiseWord';
      }
      return '$whole $rupeeWord';
    });

    // 2. Strip grouping commas in numbers: 8,500 -> 8500
    res = res.replaceAllMapped(RegExp(r'(\d+),(\d+)'), (match) {
      return '${match.group(1)}${match.group(2)}';
    });

    // 3. Percent sign
    res = res.replaceAll(RegExp(r'%'), ' $percentWord');

    // 4. Common units and symbols for TTS
    if (isEnglish) {
      res = res.replaceAll(RegExp(r'\bkg\b', caseSensitive: false), 'kilo');
      res = res.replaceAll(RegExp(r'\b(pkts?|packets)\b', caseSensitive: false), 'packet');
      res = res.replaceAll(RegExp(r'\bltr\b', caseSensitive: false), 'litre');
    }

    // 5. Remove UI markdown formatting and symbols (e.g. **, _, #, bullets, quotes)
    res = res.replaceAll(RegExp(r'[*_#•\-"`~]'), ' ');

    // 6. Fix space before punctuation
    res = res.replaceAllMapped(RegExp(r'\s+([:,!?])'), (m) => m.group(1)!);

    // 7. Collapse multiple spaces
    res = res.replaceAll(RegExp(r'\s+'), ' ').trim();

    return res;
  }
}
