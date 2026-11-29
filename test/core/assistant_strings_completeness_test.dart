import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/domain/assistant/l10n/assistant_strings.dart';
import 'package:stock_mind/domain/voice/voice_models.dart';

void main() {
  group('AssistantStrings Completeness & Multilingual Hygiene Tests', () {
    final tamilCharRegex = RegExp(r'[\u0B80-\u0BFF]');
    final digitRegex = RegExp(r'\d+');

    void verifyTemplate(
      String name,
      LocalizedText text, {
      List<String>? expectedDigits,
    }) {
      expect(
        text.en.trim(),
        isNotEmpty,
        reason: '$name: [en] variant must not be empty',
      );
      expect(
        text.ta.trim(),
        isNotEmpty,
        reason: '$name: [ta] variant must not be empty',
      );

      // Tamil Unicode check: ta must contain Tamil script; en must NOT
      expect(
        tamilCharRegex.hasMatch(text.ta),
        isTrue,
        reason:
            '$name: [ta] variant must contain Tamil script (U+0B80 to U+0BFF). Found: "${text.ta}"',
      );
      expect(
        tamilCharRegex.hasMatch(text.en),
        isFalse,
        reason:
            '$name: [en] variant must NOT contain Tamil script. Found: "${text.en}"',
      );

      // Western digits 0-9 consistency check:
      // Any numbers present in the template parameters must match across both variants identically
      final enDigits = digitRegex
          .allMatches(text.en)
          .map((m) => m.group(0)!)
          .toList();
      final taDigits = digitRegex
          .allMatches(text.ta)
          .map((m) => m.group(0)!)
          .toList();

      expect(
        taDigits,
        equals(enDigits),
        reason:
            '$name: Numbers in [ta] ($taDigits) must match [en] ($enDigits) in Western digits 0-9',
      );

      if (expectedDigits != null) {
        expect(
          enDigits,
          equals(expectedDigits),
          reason: '$name: Expected digits $expectedDigits not matched',
        );
      }
    }

    test(
      '1. General and navigation templates pass hygiene & digit preservation',
      () {
        verifyTemplate('emptyInput', AssistantStrings.emptyInput());
        verifyTemplate('actionCancelled', AssistantStrings.actionCancelled());
        verifyTemplate('cancelledShort', AssistantStrings.cancelledShort());
        verifyTemplate('noPendingActions', AssistantStrings.noPendingActions());
        verifyTemplate('readyDone', AssistantStrings.readyDone());
        verifyTemplate(
          'actionFailed',
          AssistantStrings.actionFailed('Network error 500'),
          expectedDigits: ['500'],
        );
        verifyTemplate(
          'createBillOpening',
          AssistantStrings.createBillOpening(),
        );
        verifyTemplate(
          'help',
          AssistantStrings.help(),
          expectedDigits: ['10', '50'],
        );
        verifyTemplate(
          'unknown',
          AssistantStrings.unknown(),
          expectedDigits: ['10'],
        );
      },
    );

    test(
      '2. Clarification and ambiguity templates pass hygiene & digit preservation',
      () {
        verifyTemplate(
          'whichProductAmbiguity',
          AssistantStrings.whichProductAmbiguity('Sugar', 'Toor Dal'),
        );
        verifyTemplate(
          'whatProductToSell',
          AssistantStrings.whatProductToSell(),
        );
        verifyTemplate(
          'whatQuantityToSell',
          AssistantStrings.whatQuantityToSell('Sugar', 'kg'),
          expectedDigits: ['5'],
        );
        verifyTemplate(
          'whatProductToAddStock',
          AssistantStrings.whatProductToAddStock(),
        );
        verifyTemplate(
          'whatQuantityToAddStock',
          AssistantStrings.whatQuantityToAddStock('Rice', 'kg'),
          expectedDigits: ['50'],
        );
        verifyTemplate(
          'whatProductToUpdateStock',
          AssistantStrings.whatProductToUpdateStock(),
        );
        verifyTemplate(
          'whatNewStockValue',
          AssistantStrings.whatNewStockValue('Oil'),
        );
        verifyTemplate(
          'whichProductStockToCheck',
          AssistantStrings.whichProductStockToCheck(),
        );
      },
    );

    test('3. Confirmation templates preserve exact parameters', () {
      verifyTemplate(
        'recordSaleConfirm',
        AssistantStrings.recordSaleConfirm('Sugar', 5, 'packet'),
        expectedDigits: ['5'],
      );
      verifyTemplate(
        'addStockConfirm',
        AssistantStrings.addStockConfirm('Rice', 25, 'kg'),
        expectedDigits: ['25'],
      );
      verifyTemplate(
        'updateStockConfirm',
        AssistantStrings.updateStockConfirm('Oil', 40, 'litre'),
        expectedDigits: ['40'],
      );
      verifyTemplate('genericConfirm', AssistantStrings.genericConfirm());
    });

    test('4. Execution and stock validation templates preserve numbers', () {
      verifyTemplate(
        'insufficientStock',
        AssistantStrings.insufficientStock('Sugar', 4, 10, 'kg'),
        expectedDigits: ['4', '10'],
      );
      verifyTemplate(
        'saleRecorded',
        AssistantStrings.saleRecorded('Sugar', 5, 'packet', 15),
        expectedDigits: ['5', '15'],
      );
      verifyTemplate(
        'stockAdded',
        AssistantStrings.stockAdded('Rice', 20, 'kg', 50),
        expectedDigits: ['20', '50'],
      );
      verifyTemplate(
        'stockUpdated',
        AssistantStrings.stockUpdated('Oil', 30, 'litre'),
        expectedDigits: ['30'],
      );
    });

    test('5. Purchase draft templates preserve draft IDs and costs', () {
      verifyTemplate(
        'createDraftConfirm',
        AssistantStrings.createDraftConfirm('Rice, Sugar', 4500),
        expectedDigits: ['4500'],
      );
      verifyTemplate('noReorderNeeded', AssistantStrings.noReorderNeeded());
      verifyTemplate(
        'approveDraftConfirm',
        AssistantStrings.approveDraftConfirm(3),
        expectedDigits: ['3'],
      );
      verifyTemplate(
        'draftApproved',
        AssistantStrings.draftApproved(3),
        expectedDigits: ['3'],
      );
      verifyTemplate('draftSaved', AssistantStrings.draftSaved());
      verifyTemplate(
        'noPendingDraftToApprove',
        AssistantStrings.noPendingDraftToApprove(),
      );
      verifyTemplate(
        'discardDraftConfirm',
        AssistantStrings.discardDraftConfirm(4),
        expectedDigits: ['4'],
      );
      verifyTemplate(
        'draftDiscarded',
        AssistantStrings.draftDiscarded(4),
        expectedDigits: ['4'],
      );
      verifyTemplate('draftKept', AssistantStrings.draftKept());
      verifyTemplate('noDraftToDiscard', AssistantStrings.noDraftToDiscard());
    });

    test(
      '6. Analytics and query templates preserve financial and stock figures',
      () {
        verifyTemplate(
          'todaySalesDiffHigher',
          AssistantStrings.todaySalesDiffHigher(8500, 15),
          expectedDigits: ['8500', '15'],
        );
        verifyTemplate(
          'todaySalesDiffLower',
          AssistantStrings.todaySalesDiffLower(6200, 8),
          expectedDigits: ['6200', '8'],
        );
        verifyTemplate(
          'todaySalesNoYesterday',
          AssistantStrings.todaySalesNoYesterday(7400),
          expectedDigits: ['7400'],
        );
        verifyTemplate(
          'monthlyProfit',
          AssistantStrings.monthlyProfit(35000, 150000, 115000),
          expectedDigits: ['35000', '150000', '115000'],
        );
        verifyTemplate(
          'bestSeller',
          AssistantStrings.bestSeller('Toor Dal', 42, 5800),
          expectedDigits: ['42', '5800'],
        );
        verifyTemplate('noBestSellers', AssistantStrings.noBestSellers());
        verifyTemplate(
          'slowMovers',
          AssistantStrings.slowMovers('Biscuits (stock 80)'),
          expectedDigits: ['80'],
        );
        verifyTemplate('noSlowMovers', AssistantStrings.noSlowMovers());
        verifyTemplate(
          'lowStock',
          AssistantStrings.lowStock(3, 'Rice (4 kg), Sugar (2 kg)'),
          expectedDigits: ['3', '4', '2'],
        );
        verifyTemplate('noLowStock', AssistantStrings.noLowStock());
        verifyTemplate(
          'expiringProducts',
          AssistantStrings.expiringProducts(2, 'Milk', 4),
          expectedDigits: ['2', '4'],
        );
        verifyTemplate(
          'noExpiringProducts',
          AssistantStrings.noExpiringProducts(10),
          expectedDigits: ['10'],
        );
        verifyTemplate(
          'whatToOrder',
          AssistantStrings.whatToOrder('Sugar (order 20 kg)'),
          expectedDigits: ['20'],
        );
        verifyTemplate(
          'salesTip',
          AssistantStrings.salesTip(
            'Maintain safety stock',
            'Stock 10 kg minimum',
          ),
          expectedDigits: ['10'],
        );
        verifyTemplate('defaultSalesTip', AssistantStrings.defaultSalesTip());
        verifyTemplate(
          'dailyReportSummary',
          AssistantStrings.dailyReportSummary(12500, 3200, 2),
          expectedDigits: ['12500', '3200', '2'],
        );
        verifyTemplate(
          'productStockDetails',
          AssistantStrings.productStockDetails('Wheat Flour', 28, 'kg', 10),
          expectedDigits: ['28', '10'],
        );
      },
    );

    test('7. Domain explanation templates preserve calculation numbers', () {
      verifyTemplate(
        'reorderUrgent',
        AssistantStrings.reorderUrgent('Sugar', 5, 12, 15),
        expectedDigits: ['5', '12', '15'],
      );
      verifyTemplate(
        'reorderSoon',
        AssistantStrings.reorderSoon('Rice', 18, 8, 2),
        expectedDigits: ['18', '8', '2'],
      );
      verifyTemplate(
        'reorderSafe',
        AssistantStrings.reorderSafe('Oil', 45, 'litre'),
        expectedDigits: ['45'],
      );
      verifyTemplate('reorderBatchSafe', AssistantStrings.reorderBatchSafe());
      verifyTemplate(
        'reorderBatchSummary',
        AssistantStrings.reorderBatchSummary(3, 2, 7800),
        expectedDigits: ['3', '2', '7800'],
      );
      verifyTemplate(
        'discountSafe',
        AssistantStrings.discountSafe('Tea Powder', 10, 100, 90, 25),
        expectedDigits: ['10', '100', '90', '25'],
      );
      verifyTemplate(
        'discountUnsafe',
        AssistantStrings.discountUnsafe('Sugar', 5, 45, 40),
        expectedDigits: ['5', '45', '40'],
      );
      verifyTemplate(
        'demandForecast',
        AssistantStrings.demandForecast('Sunflower Oil', 35, 'litre', 12),
        expectedDigits: ['7', '35', '12'],
      );
      verifyTemplate(
        'expiredProductAlert',
        AssistantStrings.expiredProductAlert('Chips'),
      );
      verifyTemplate(
        'expiringProductAlert',
        AssistantStrings.expiringProductAlert('Noodles', 6),
        expectedDigits: ['6'],
      );
      verifyTemplate(
        'salesComparisonUp',
        AssistantStrings.salesComparisonUp(
          'Today',
          8500,
          'Yesterday',
          1200,
          16,
        ),
        expectedDigits: ['8500', '1200', '16'],
      );
      verifyTemplate(
        'salesComparisonDown',
        AssistantStrings.salesComparisonDown(
          'This week',
          45000,
          'Last week',
          5000,
          10,
        ),
        expectedDigits: ['45000', '5000', '10'],
      );
      verifyTemplate(
        'salesComparisonNeutral',
        AssistantStrings.salesComparisonNeutral(
          'This month',
          120000,
          'Last month',
        ),
        expectedDigits: ['120000'],
      );
      verifyTemplate(
        'dailyReportExplanation',
        AssistantStrings.dailyReportExplanation(9800, 2400, 18, 2),
        expectedDigits: ['9800', '2400', '18', '2'],
      );
      verifyTemplate(
        'monthlyReportExplanation',
        AssistantStrings.monthlyReportExplanation(
          'November',
          2026,
          185000,
          130000,
          25000,
          30000,
        ),
        expectedDigits: ['2026', '185000', '130000', '25000', '30000'],
      );
      verifyTemplate(
        'salesTrendExplanation',
        AssistantStrings.salesTrendExplanation(54000, 7714),
        expectedDigits: ['7', '54000', '7714'],
      );
      verifyTemplate(
        'bestSellersExplanation',
        AssistantStrings.bestSellersExplanation(5, 7),
        expectedDigits: ['7', '5'],
      );
    });

    test(
      '8. Action button labels and chips provide complete localized text',
      () {
        verifyTemplate('buttonYes', AssistantStrings.buttonYes());
        verifyTemplate('buttonNo', AssistantStrings.buttonNo());
        verifyTemplate('buttonApprove', AssistantStrings.buttonApprove());
        verifyTemplate('buttonLeaveDraft', AssistantStrings.buttonLeaveDraft());
        verifyTemplate('buttonDiscard', AssistantStrings.buttonDiscard());
        verifyTemplate('buttonDraftOrder', AssistantStrings.buttonDraftOrder());
        verifyTemplate('buttonCancel', AssistantStrings.buttonCancel());

        for (final lang in AppLanguage.values) {
          final chips = AssistantStrings.suggestionChips(lang);
          expect(chips, isNotEmpty);
          expect(chips.length, greaterThanOrEqualTo(5));
          if (lang == AppLanguage.english) {
            for (final chip in chips) {
              expect(
                tamilCharRegex.hasMatch(chip),
                isFalse,
                reason:
                    'Chips in $lang must NOT contain Tamil Unicode: "$chip"',
              );
              for (final rune in chip.runes) {
                expect(rune < 0x0B80 || rune > 0x0BFF, isTrue);
              }
            }
          } else if (lang == AppLanguage.tamil) {
            for (final chip in chips) {
              expect(
                tamilCharRegex.hasMatch(chip),
                isTrue,
                reason: 'Chips in Tamil must contain Tamil Unicode: "$chip"',
              );
            }
          }
        }
      },
    );
  });
}
