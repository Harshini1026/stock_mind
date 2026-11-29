import '../../core/l10n/app_language.dart';

/// Pure domain helper that formats stock movement ledger notes and types
/// into localized, human-friendly presentation text.
class StockMovementDisplayMapper {
  const StockMovementDisplayMapper._();

  /// Localizes stock movement type: purchase, sale, manual.
  static String formatMovementType(String type, AppLanguage language) {
    final lower = type.trim().toLowerCase();
    switch (lower) {
      case 'purchase':
        return language == AppLanguage.tamil ? 'வாங்குதல்' : 'Purchase';
      case 'sale':
        return language == AppLanguage.tamil ? 'விற்பனை' : 'Sale';
      case 'manual':
        return language == AppLanguage.tamil ? 'கைமுறை' : 'Manual';
      default:
        return type;
    }
  }

  /// Formats raw database notes (e.g. "Sale invoice #3 (Rice)",
  /// "Restock simulation from Draft #2", "Opening stock count") into clean
  /// localized text without duplicating product names.
  static String formatNote(String? rawNote, AppLanguage language) {
    if (rawNote == null || rawNote.trim().isEmpty) {
      return language == AppLanguage.tamil ? 'குறிப்பு இல்லை' : 'No notes';
    }

    final trimmed = rawNote.trim();

    // Sale invoice #3 (Rice) or Bill #3 (Cash, Voice)
    final saleMatch = RegExp(
      r'(?:sale\s*(?:invoice|bill)?|bill)\s*#\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (saleMatch != null) {
      final id = saleMatch.group(1);
      return language == AppLanguage.tamil
          ? 'விற்பனை பில் #$id'
          : 'Sale bill #$id';
    }

    // Restock simulation from Draft #2 or Purchase #2 or Draft #2
    final purchaseMatch = RegExp(
      r'(?:purchase|restock.*draft|draft)\s*#\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (purchaseMatch != null) {
      final id = purchaseMatch.group(1);
      return language == AppLanguage.tamil
          ? 'கொள்முதல் #$id'
          : 'Purchase #$id';
    }

    // Opening stock / Opening inventory creation / Opening stock count
    if (RegExp(r'opening\s*(?:stock|inventory)', caseSensitive: false).hasMatch(trimmed)) {
      return language == AppLanguage.tamil ? 'தொடக்க இருப்பு' : 'Opening stock';
    }

    // Manual adjustment / Voice stock adjustment
    if (RegExp(r'manual\s*adjust', caseSensitive: false).hasMatch(trimmed)) {
      return language == AppLanguage.tamil ? 'கைமுறை சரிசெய்தல்' : 'Manual adjustment';
    }

    // Voice sale
    if (RegExp(r'voice\s*sale', caseSensitive: false).hasMatch(trimmed)) {
      return language == AppLanguage.tamil ? 'குரல் விற்பனை' : 'Voice sale';
    }

    // Voice stock addition / adjustment
    if (RegExp(r'voice\s*stock', caseSensitive: false).hasMatch(trimmed)) {
      return language == AppLanguage.tamil ? 'குரல் இருப்பு சரிசெய்தல்' : 'Voice stock adjustment';
    }

    return trimmed;
  }
}
