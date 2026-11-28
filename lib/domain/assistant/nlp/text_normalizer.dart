/// Normalizes text from speech recognition across English, Tanglish, and Tamil script.
class TextNormalizer {
  const TextNormalizer._();

  static const Map<String, String> _tamilScriptLexicon = {
    // Verbs / Actions
    'விற்பனை': 'sales',
    'விற்றது': 'sell',
    'வித்தேன்': 'sell',
    'விற்றேன்': 'sell',
    'வித்த': 'sell',
    'விற்று': 'sell',
    'வித்தது': 'sell',
    'சேல்': 'sell',
    'வாங்கியது': 'vandhuchu',
    'வந்தது': 'vandhuchu',
    'சேர்த்தேன்': 'vandhuchu',
    'சேர்க்கவும்': 'vandhuchu',
    'சேர்க்க': 'vandhuchu',
    'சேர்த்து': 'vandhuchu',
    'சேர்': 'vandhuchu',
    'ஆர்டர்': 'order',
    'மாற்றவும்': 'maathu',
    'மாற்று': 'maathu',
    'ஆக்கு': 'aakku',
    'லாபம்': 'profit',
    'இருப்பு': 'stock',
    'வரவு': 'revenue',
    'செலவு': 'expense',
    'அறிக்கை': 'report',
    'உதவி': 'help',
    'வரைவு': 'draft',
    'டிராஃப்ட்': 'draft',
    'கொள்முதல்': 'purchase',
    'தயார்': 'ready',
    'பில்': 'bill',
    'புது': 'new',
    'அப்ரூவ்': 'approve',
    'அதிக': 'adhigam',
    'குறைந்த': 'kammi',
    'காலாவதியாகும்': 'expire',
    'காலாவதி': 'expire',
    'ஆகாத': 'pogatha',
    'வசூல்': 'collection',
    'பொருட்கள்': 'items',
    'பொருள்': 'item',
    'யோசனை': 'tips',

    // Time
    'இன்றைய': 'innaiku',
    'இன்று': 'innaiku',
    'இன்னைக்கு': 'innaiku',
    'நேற்று': 'nethu',
    'மாதம்': 'month',
    'மாசம்': 'month',
    'தினசரி': 'daily',

    // Confirmation
    'ஆம்': 'aama',
    'ஆமா': 'aama',
    'சரி': 'sari',
    'உறுதி': 'confirm',
    'போடு': 'podu',
    'இல்லை': 'illa',
    'வேண்டாம்': 'venaam',
    'நிறுத்து': 'stop',
    'ரத்து': 'cancel',
    'கேன்சல்': 'cancel',

    // Units
    'பாக்கெட்': 'packet',
    'கிலோ': 'kg',
    'லிட்டர்': 'litre',
    'பீஸ்': 'piece',
    'எண்ணிக்கை': 'piece',

    // Common Grocery Products in Tamil
    'சர்க்கரை': 'sugar',
    'சீனி': 'sugar',
    'சக்கரை': 'sugar',
    'அரிசி': 'rice',
    'பொன்னி': 'rice',
    'எண்ணெய்': 'oil',
    'பருப்பு': 'dal',
    'துவரம்பருப்பு': 'toordal',
    'உப்பு': 'salt',
    'டீ': 'tea',
    'தேயிலை': 'tea',
    'பிஸ்கட்': 'biscuits',
    'கோதுமை': 'wheat',
    'மாவு': 'flour',
    'பால்': 'milk',
    'சோப்பு': 'soap',
    'சோப்': 'soap',
    'சர்ப்': 'surf',
    'மஞ்சள்': 'turmeric',
    'காபி': 'coffee',
    'நூடுல்ஸ்': 'noodles',
    'சிப்ஸ்': 'chips',
  };

  /// Normalizes raw input string for NLP parsing.
  static String normalize(String rawText) {
    if (rawText.isEmpty) return '';

    // 1. Lowercase and replace Tamil script tokens with canonical tokens
    String text = rawText.toLowerCase();

    // Replace Tamil script words using lexicon (longest match first to avoid partial replacement)
    final sortedEntries = _tamilScriptLexicon.entries.toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));
    for (final entry in sortedEntries) {
      text = text.replaceAll(entry.key, ' ${entry.value} ');
    }

    // Strip apostrophes so "don't" becomes "dont", "today's" becomes "todays"
    text = text.replaceAll("'", "");

    // 2. Strip punctuation while preserving alphanumeric and Tamil characters (\u0B80-\u0BFF)
    text = text.replaceAll(RegExp(r'[^\w\s\u0B80-\u0BFF]'), ' ');

    // 3. Collapse repeated identical characters (e.g. "sellll" -> "sell", "suuuugar" -> "sugar")
    // Replace 3 or more of same letter with at most 2
    text = text.replaceAllMapped(
      RegExp(r'([a-zA-Z])\1{2,}'),
      (match) => '${match.group(1)}${match.group(1)}',
    );

    // 4. Clean extra whitespaces
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    return text;
  }

  /// Converts Tanglish phonetics to canonical phonetic representation.
  static String toPhoneticCanonical(String normalizedText) {
    String text = ' $normalizedText ';

    // Replace common Tanglish phonetic variations:
    // th / dh / t -> d
    text = text.replaceAll('th', 'd');
    text = text.replaceAll('dh', 'd');
    text = text.replaceAll('t', 'd');

    // aa -> a, ee -> i, oo -> u, ai / ei -> a
    text = text.replaceAll('aa', 'a');
    text = text.replaceAll('ee', 'i');
    text = text.replaceAll('oo', 'u');
    text = text.replaceAll('ai', 'a');
    text = text.replaceAll('ei', 'a');

    // zh -> l, w -> v, sh -> s, ng -> n
    text = text.replaceAll('zh', 'l');
    text = text.replaceAll('w', 'v');
    text = text.replaceAll('sh', 's');
    text = text.replaceAll('ng', 'n');

    // Remove duplicates like dd, ss, tt to single
    text = text.replaceAllMapped(RegExp(r'([a-z])\1+'), (match) => match.group(1)!);

    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
