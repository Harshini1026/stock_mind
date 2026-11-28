import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/domain/assistant/engine/number_guard.dart';

void main() {
  group('NumberGuard Tests', () {
    final facts = {
      'sales': 8500.0,
      'profit': 2100.0,
      'lowStockCount': 3,
      'topProduct': 'Sugar',
      'sugarStock': 75,
    };

    test('validates when all numbers are from facts', () {
      final validText = 'Innaiku sales 8500 rupees, estimated profit 2100 rupees. 3 products low stock-la irukku.';
      expect(NumberGuard.validate(text: validText, verifiedFacts: facts), isTrue);
    });

    test('accepts formatted numbers like 8,500', () {
      final validFormatted = 'Sales ₹8,500 vandhuchu.';
      expect(NumberGuard.validate(text: validFormatted, verifiedFacts: facts), isTrue);
    });

    test('rejects hallucinated or invented numbers', () {
      // 9500 was NOT in facts!
      final hallucinatedText = 'Innaiku sales 9500 rupees vandhuchu.';
      expect(NumberGuard.validate(text: hallucinatedText, verifiedFacts: facts), isFalse);
    });

    test('rejects invented profit number', () {
      // 2500 was NOT in facts (actual is 2100)
      final hallucinatedText = 'Profit approx 2500 rupees.';
      expect(NumberGuard.validate(text: hallucinatedText, verifiedFacts: facts), isFalse);
    });

    test('validates when no numbers in text', () {
      expect(
        NumberGuard.validate(text: 'Ella items-um safe-a irukku.', verifiedFacts: facts),
        isTrue,
      );
    });
  });
}
