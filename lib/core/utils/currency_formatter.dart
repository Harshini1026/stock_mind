import 'package:intl/intl.dart';

/// Formatter utilities for Indian Rupee (₹) currency formatting.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inrWithDecimals = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrWithoutDecimals = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// Format an amount with ₹ symbol and 2 decimal places (e.g. ₹1,234.50).
  static String format(num amount) {
    return _inrWithDecimals.format(amount);
  }

  /// Format an amount with ₹ symbol and no decimals (e.g. ₹1,235).
  static String formatCompact(num amount) {
    return _inrWithoutDecimals.format(amount);
  }
}

/// Extension on num for convenient currency formatting.
extension CurrencyFormattingExtension on num {
  /// Format as ₹1,234.50
  String toInr() => CurrencyFormatter.format(this);

  /// Format as ₹1,234
  String toInrCompact() => CurrencyFormatter.formatCompact(this);
}

/// Helper function to format an amount as ₹1,234.50.
String formatRupees(num amount) => CurrencyFormatter.format(amount);

