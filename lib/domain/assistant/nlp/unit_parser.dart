/// Parses product quantity units from spoken utterances.
class UnitParser {
  const UnitParser._();

  static const Map<String, String> _unitMap = {
    // Packet
    'packet': 'packet',
    'packets': 'packet',
    'pkt': 'packet',
    'pkts': 'packet',
    'paaket': 'packet',
    'pakket': 'packet',
    'பாக்கெட்': 'packet',

    // Kg
    'kg': 'kg',
    'kgs': 'kg',
    'kilo': 'kg',
    'kilos': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'கிலோ': 'kg',

    // Litre
    'litre': 'litre',
    'litres': 'litre',
    'liter': 'litre',
    'liters': 'litre',
    'ltr': 'litre',
    'ltrs': 'litre',
    'litar': 'litre',
    'லிட்டர்': 'litre',

    // Piece
    'piece': 'piece',
    'pieces': 'piece',
    'pc': 'piece',
    'pcs': 'piece',
    'number': 'piece',
    'numbers': 'piece',
    'nos': 'piece',
    'item': 'piece',
    'items': 'piece',
    'பீஸ்': 'piece',
    'எண்ணிக்கை': 'piece',
  };

  /// Parses the unit from tokens or returns null if not specified.
  static String? parseUnit(String text) {
    if (text.isEmpty) return null;
    final tokens = text.toLowerCase().split(RegExp(r'\s+'));

    for (final token in tokens) {
      final clean = token.replaceAll(RegExp(r'[^\w\u0B80-\u0BFF]'), '');
      final mapped = _unitMap[clean];
      if (mapped != null) return mapped;
    }

    return null;
  }
}
