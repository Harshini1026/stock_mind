/// Parses quantities and numbers from speech transcripts across digits,
/// English words, Tanglish number words, and Tamil script.
class NumberParser {
  const NumberParser._();

  static const Map<String, double> _exactWordValues = {
    // English words
    'zero': 0.0,
    'one': 1.0,
    'two': 2.0,
    'three': 3.0,
    'four': 4.0,
    'five': 5.0,
    'six': 6.0,
    'seven': 7.0,
    'eight': 8.0,
    'nine': 9.0,
    'ten': 10.0,
    'eleven': 11.0,
    'twelve': 12.0,
    'thirteen': 13.0,
    'fourteen': 14.0,
    'fifteen': 15.0,
    'sixteen': 16.0,
    'seventeen': 17.0,
    'eighteen': 18.0,
    'nineteen': 19.0,
    'twenty': 20.0,
    'thirty': 30.0,
    'forty': 40.0,
    'fifty': 50.0,
    'sixty': 60.0,
    'seventy': 70.0,
    'eighty': 80.0,
    'ninety': 90.0,
    'hundred': 100.0,

    // Tamil single digits (Latin & Tamil script)
    'onru': 1.0,
    'ondru': 1.0,
    'onnu': 1.0,
    'oru': 1.0,
    'ஒன்று': 1.0,
    'ஒன்னு': 1.0,
    'ஒரு': 1.0,

    'rendu': 2.0,
    'irandu': 2.0,
    'irundu': 2.0,
    'இரண்டு': 2.0,
    'ரெண்டு': 2.0,

    'moonu': 3.0,
    'moondru': 3.0,
    'முன்று': 3.0,
    'மூன்று': 3.0,
    'மூணு': 3.0,

    'naalu': 4.0,
    'naangu': 4.0,
    'நான்கு': 4.0,
    'நாலு': 4.0,

    'anju': 5.0,
    'aindhu': 5.0,
    'ainthu': 5.0,
    'ஐந்து': 5.0,
    'அஞ்சு': 5.0,

    'aaru': 6.0,
    'ஆறு': 6.0,

    'ezhu': 7.0,
    'yelu': 7.0,
    'ஏழு': 7.0,

    'ettu': 8.0,
    'எட்டு': 8.0,

    'onbadhu': 9.0,
    'onbathu': 9.0,
    'ombadhu': 9.0,
    'ombathu': 9.0,
    'ஒன்பது': 9.0,

    'pathu': 10.0,
    'பத்து': 10.0,

    // 11-19
    'pathinonu': 11.0,
    'pathinonru': 11.0,
    'pathinondru': 11.0,
    'பதினொன்று': 11.0,

    'pannirandu': 12.0,
    'panrendu': 12.0,
    'பன்னிரண்டு': 12.0,

    'pathinmoondru': 13.0,
    'pathinmoonu': 13.0,
    'பதின்மூன்று': 13.0,

    'pathinnaalu': 14.0,
    'pathinnaangu': 14.0,
    'பதினான்கு': 14.0,

    'pathinaindhu': 15.0,
    'pathinanju': 15.0,
    'pathinaintu': 15.0,
    'பதினைந்து': 15.0,

    'pathinaaru': 16.0,
    'பதினாறு': 16.0,

    'pathinezhu': 17.0,
    'பதினேழு': 17.0,

    'pathinettu': 18.0,
    'பதினெட்டு': 18.0,

    'patthonbadhu': 19.0,
    'patthombadhu': 19.0,
    'பத்தொன்பது': 19.0,

    // Tens
    'irubathu': 20.0,
    'இருபது': 20.0,
    'muppathu': 30.0,
    'முப்பது': 30.0,
    'naarpathu': 40.0,
    'narpathu': 40.0,
    'நாற்பது': 40.0,
    'aimbathu': 50.0,
    'ஐம்பது': 50.0,
    'arubathu': 60.0,
    'அறுபது': 60.0,
    'ezhubathu': 70.0,
    'எழுபது': 70.0,
    'enpathu': 80.0,
    'எண்பது': 80.0,
    'thonnooru': 90.0,
    'தொண்ணூறு': 90.0,
    'nooru': 100.0,
    'நூறு': 100.0,

    // Fractions
    'half': 0.5,
    'ara': 0.5,
    'arai': 0.5,
    'அரை': 0.5,

    'quarter': 0.25,
    'kaal': 0.25,
    'கால்': 0.25,

    'mukkal': 0.75,
    'முக்கால்': 0.75,

    'ondra': 1.5,
    'onra': 1.5,
    'renda': 2.5,
    'iranda': 2.5,
  };

  static const Map<String, double> _tamilTensPrefixes = {
    'irubathi': 20.0,
    'irubathu': 20.0,
    'muppathi': 30.0,
    'muppathu': 30.0,
    'naarpathi': 40.0,
    'naarpathu': 40.0,
    'narpathi': 40.0,
    'aimbathi': 50.0,
    'aimbathu': 50.0,
    'arubathi': 60.0,
    'ezhubathi': 70.0,
    'enpathi': 80.0,
    'thonnoothi': 90.0,
  };

  /// Returns true if the token is a recognizable number or number prefix.
  static bool isNumberToken(String token) {
    final clean = token.toLowerCase().replaceAll(RegExp(r'[^\w\u0B80-\u0BFF]'), '');
    if (clean.isEmpty) return false;
    if (RegExp(r'^\d+(\.\d+)?$').hasMatch(clean)) return true;
    if (_exactWordValues.containsKey(clean)) return true;
    for (final prefix in _tamilTensPrefixes.keys) {
      if (clean.startsWith(prefix)) return true;
    }
    return false;
  }

  /// Parses the primary quantity from the text, returning null if none found.
  static double? parseQuantity(String text) {
    if (text.isEmpty) return null;

    final lower = text.toLowerCase();

    // 1. Look for explicit digits or decimals (e.g. "10", "15.5", "0.5")
    final digitMatch = RegExp(r'\b(\d+(?:\.\d+)?)\b').firstMatch(lower);
    if (digitMatch != null) {
      return double.tryParse(digitMatch.group(1)!);
    }

    // 2. Tokenize words
    final tokens = lower.replaceAll(RegExp(r'[^\w\u0B80-\u0BFF]'), ' ').split(RegExp(r'\s+'));

    // Check for two-word compounds:
    // e.g. "twenty five", "irubathi anju", "one and half", "rendu arai"
    for (int i = 0; i < tokens.length - 1; i++) {
      final w1 = tokens[i];
      final w2 = tokens[i + 1];

      // English tens + unit: e.g. "twenty" + "five"
      final val1 = _exactWordValues[w1];
      final val2 = _exactWordValues[w2];

      if (val1 != null && val2 != null) {
        if (val1 >= 20.0 && val1 < 100.0 && val2 < 10.0) {
          return val1 + val2;
        }
        // Unit + fraction: e.g. "rendu" + "arai" (2.5), "two" + "half"
        if (val2 == 0.5 || val2 == 0.25 || val2 == 0.75) {
          return val1 + val2;
        }
      }

      // Tamil prefix + unit: e.g. "irubathi" + "anju"
      final tensVal = _tamilTensPrefixes[w1];
      if (tensVal != null && val2 != null && val2 < 10.0) {
        return tensVal + val2;
      }

      // "one and half"
      if (i < tokens.length - 2 && w1 == 'one' && w2 == 'and' && tokens[i + 2] == 'half') {
        return 1.5;
      }
    }

    // Single-word compound like "irubathianju"
    for (final token in tokens) {
      for (final prefix in _tamilTensPrefixes.entries) {
        if (token.startsWith(prefix.key) && token.length > prefix.key.length) {
          final suffix = token.substring(prefix.key.length);
          final unitVal = _exactWordValues[suffix];
          if (unitVal != null && unitVal < 10.0) {
            return prefix.value + unitVal;
          }
        }
      }
    }

    // 3. Look for single word match
    for (final token in tokens) {
      final val = _exactWordValues[token];
      if (val != null) {
        return val;
      }
    }

    return null;
  }
}
