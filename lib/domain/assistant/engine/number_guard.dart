/// Safety validator to ensure Gemini generated text never hallucinated new numbers.
/// Every number spoken or displayed MUST appear in the verified facts.
class NumberGuard {
  const NumberGuard._();

  /// Validates that all numbers present in [text] exist within [verifiedFacts] or [userText].
  /// Returns `true` if valid, `false` if any unverified or hallucinated number is found.
  static bool validate({
    required String text,
    required Map<String, dynamic> verifiedFacts,
    String? userText,
  }) {
    if (text.isEmpty) return true;

    // 1. Extract all allowed numbers from verified facts and user text
    final allowedNumbers = <double>{};
    _extractNumbersFromObject(verifiedFacts, allowedNumbers);
    if (userText != null && userText.isNotEmpty) {
      _extractNumbersFromObject(userText, allowedNumbers);
    }

    // 2. Extract all numbers from generated text
    final textNumbers = extractNumbersFromText(text);

    // 3. Verify each number in generated text against allowed numbers
    for (final num in textNumbers) {
      bool matched = false;
      for (final allowed in allowedNumbers) {
        if ((num - allowed).abs() < 0.001) {
          matched = true;
          break;
        }
      }
      if (!matched) {
        // Hallucinated number detected!
        return false;
      }
    }

    return true;
  }

  /// Extracts numeric values from a text string, stripping commas and currency symbols.
  static List<double> extractNumbersFromText(String text) {
    final clean = text.replaceAll(',', '').replaceAll('₹', ' ');
    final matches = RegExp(r'\b\d+(?:\.\d+)?\b').allMatches(clean);

    final nums = <double>[];
    for (final m in matches) {
      final parsed = double.tryParse(m.group(0)!);
      if (parsed != null) {
        nums.add(parsed);
      }
    }
    return nums;
  }

  static void _extractNumbersFromObject(dynamic obj, Set<double> target) {
    if (obj == null) return;

    if (obj is num) {
      target.add(obj.toDouble());
    } else if (obj is String) {
      for (final n in extractNumbersFromText(obj)) {
        target.add(n);
      }
    } else if (obj is Map) {
      for (final v in obj.values) {
        _extractNumbersFromObject(v, target);
      }
    } else if (obj is Iterable) {
      for (final item in obj) {
        _extractNumbersFromObject(item, target);
      }
    }
  }
}
