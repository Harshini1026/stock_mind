/// Helper to transform display text into phonetic, TTS-friendly speech text.
/// Converts currency symbols to words, expands grocery abbreviations, and strips commas.
class TtsTextHelper {
  const TtsTextHelper._();

  /// Converts text with ₹, numbers, and abbreviations to smooth speech-friendly text.
  static String formatForSpeech(String text) {
    if (text.isEmpty) return '';

    String res = text;

    // 1. Currency formatting:
    // ₹8,500.50 -> 8500 rupees 50 paise
    // ₹8,500 -> 8500 rupees
    res = res.replaceAllMapped(RegExp(r'₹\s*(\d[\d,]*)(?:\.(\d+))?'), (match) {
      final whole = match.group(1)!.replaceAll(',', '');
      final decimal = match.group(2);
      if (decimal != null && int.tryParse(decimal) != null && int.parse(decimal) > 0) {
        return '$whole rupees $decimal paise';
      }
      return '$whole rupees';
    });

    // 2. Strip grouping commas in numbers: 8,500 -> 8500
    res = res.replaceAllMapped(RegExp(r'(\d+),(\d+)'), (match) {
      return '${match.group(1)}${match.group(2)}';
    });

    // 3. Common units and symbols for TTS
    res = res.replaceAll(RegExp(r'\bkg\b', caseSensitive: false), 'kilo');
    res = res.replaceAll(RegExp(r'\bpkts?\b', caseSensitive: false), 'packet');
    res = res.replaceAll(RegExp(r'\bltr\b', caseSensitive: false), 'litre');
    res = res.replaceAll(RegExp(r'%'), ' percent');

    // 4. Remove UI markdown formatting (e.g. **, _, #, bullets)
    res = res.replaceAll(RegExp(r'[*_#•\-]'), ' ');

    // 5. Collapse multiple spaces
    res = res.replaceAll(RegExp(r'\s+'), ' ').trim();

    return res;
  }
}
