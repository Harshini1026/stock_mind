import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/l10n/app_language.dart';
import 'package:stock_mind/domain/inventory/stock_movement_display_mapper.dart';

void main() {
  group('StockMovementDisplayMapper Tests', () {
    test('localizes movement types correctly in English and Tamil', () {
      expect(
        StockMovementDisplayMapper.formatMovementType('purchase', AppLanguage.english),
        equals('Purchase'),
      );
      expect(
        StockMovementDisplayMapper.formatMovementType('purchase', AppLanguage.tamil),
        equals('வாங்குதல்'),
      );

      expect(
        StockMovementDisplayMapper.formatMovementType('sale', AppLanguage.english),
        equals('Sale'),
      );
      expect(
        StockMovementDisplayMapper.formatMovementType('sale', AppLanguage.tamil),
        equals('விற்பனை'),
      );

      expect(
        StockMovementDisplayMapper.formatMovementType('manual', AppLanguage.english),
        equals('Manual'),
      );
      expect(
        StockMovementDisplayMapper.formatMovementType('manual', AppLanguage.tamil),
        equals('கைமுறை'),
      );
    });

    test('maps sale invoice notes into clean localized text', () {
      const enNote = 'Sale invoice #3 (Rice)';
      expect(
        StockMovementDisplayMapper.formatNote(enNote, AppLanguage.english),
        equals('Sale bill #3'),
      );
      expect(
        StockMovementDisplayMapper.formatNote(enNote, AppLanguage.tamil),
        equals('விற்பனை பில் #3'),
      );

      const billNote = 'Bill #42 (Cash, Voice)';
      expect(
        StockMovementDisplayMapper.formatNote(billNote, AppLanguage.english),
        equals('Sale bill #42'),
      );
      expect(
        StockMovementDisplayMapper.formatNote(billNote, AppLanguage.tamil),
        equals('விற்பனை பில் #42'),
      );
    });

    test('maps purchase and draft notes into clean localized text', () {
      const draftNote = 'Restock simulation from Draft #2';
      expect(
        StockMovementDisplayMapper.formatNote(draftNote, AppLanguage.english),
        equals('Purchase #2'),
      );
      expect(
        StockMovementDisplayMapper.formatNote(draftNote, AppLanguage.tamil),
        equals('கொள்முதல் #2'),
      );

      const purchaseNote = 'Purchase #15';
      expect(
        StockMovementDisplayMapper.formatNote(purchaseNote, AppLanguage.english),
        equals('Purchase #15'),
      );
      expect(
        StockMovementDisplayMapper.formatNote(purchaseNote, AppLanguage.tamil),
        equals('கொள்முதல் #15'),
      );
    });

    test('maps opening stock and manual adjustment notes', () {
      expect(
        StockMovementDisplayMapper.formatNote('Opening stock count', AppLanguage.english),
        equals('Opening stock'),
      );
      expect(
        StockMovementDisplayMapper.formatNote('Opening inventory creation', AppLanguage.tamil),
        equals('தொடக்க இருப்பு'),
      );

      expect(
        StockMovementDisplayMapper.formatNote('Manual adjustment', AppLanguage.english),
        equals('Manual adjustment'),
      );
      expect(
        StockMovementDisplayMapper.formatNote('Manual adjustment', AppLanguage.tamil),
        equals('கைமுறை சரிசெய்தல்'),
      );
    });

    test('handles voice notes, empty notes, and fallback notes', () {
      expect(
        StockMovementDisplayMapper.formatNote('Voice sale recorded', AppLanguage.english),
        equals('Voice sale'),
      );
      expect(
        StockMovementDisplayMapper.formatNote('Voice sale recorded', AppLanguage.tamil),
        equals('குரல் விற்பனை'),
      );

      expect(
        StockMovementDisplayMapper.formatNote(null, AppLanguage.english),
        equals('No notes'),
      );
      expect(
        StockMovementDisplayMapper.formatNote('', AppLanguage.tamil),
        equals('குறிப்பு இல்லை'),
      );

      expect(
        StockMovementDisplayMapper.formatNote('Damage replacement', AppLanguage.english),
        equals('Damage replacement'),
      );
    });
  });
}
