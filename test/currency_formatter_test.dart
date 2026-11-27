import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/utils/currency_formatter.dart';

void main() {
  group('CurrencyFormatter tests', () {
    test('formats rupee with decimals correctly for en_IN', () {
      expect(CurrencyFormatter.format(1234.50), '₹1,234.50');
      expect(CurrencyFormatter.format(60), '₹60.00');
      expect(CurrencyFormatter.format(100000), '₹1,00,000.00');
    });

    test('formats rupee compact without decimals correctly', () {
      expect(CurrencyFormatter.formatCompact(1234.50), '₹1,235');
      expect(CurrencyFormatter.formatCompact(60), '₹60');
      expect(CurrencyFormatter.formatCompact(100000), '₹1,00,000');
    });

    test('extension methods work as expected', () {
      expect(145.toInr(), '₹145.00');
      expect(145.toInrCompact(), '₹145');
    });
  });
}
