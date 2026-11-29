import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/l10n/ui_strings.dart';
import 'package:stock_mind/domain/voice/voice_models.dart';

void main() {
  group('UiStrings Completeness & Multilingual Hygiene Tests', () {
    final tamilCharRegex = RegExp(r'[\u0B80-\u0BFF]');
    final digitRegex = RegExp(r'\d+');

    void verifyText(String name, LocalizedText text, {List<String>? expectedDigits}) {
      expect(text.en.trim(), isNotEmpty, reason: '$name: [en] variant must not be empty');
      expect(text.ta.trim(), isNotEmpty, reason: '$name: [ta] variant must not be empty');
      expect(text.tanglish.trim(), isNotEmpty, reason: '$name: [tanglish] variant must not be empty');

      // Tamil Unicode check: ta must contain Tamil script; en and tanglish must NOT
      expect(
        tamilCharRegex.hasMatch(text.ta),
        isTrue,
        reason: '$name: [ta] variant must contain Tamil script (U+0B80 to U+0BFF). Found: "${text.ta}"',
      );
      expect(
        tamilCharRegex.hasMatch(text.en),
        isFalse,
        reason: '$name: [en] variant must NOT contain Tamil script. Found: "${text.en}"',
      );
      expect(
        tamilCharRegex.hasMatch(text.tanglish),
        isFalse,
        reason: '$name: [tanglish] variant must NOT contain Tamil script (U+0B80 to U+0BFF). Found: "${text.tanglish}"',
      );

      // Strict rune-level assertion: absolutely zero code points in U+0B80..U+0BFF in tanglish
      for (final rune in text.tanglish.runes) {
        expect(
          rune < 0x0B80 || rune > 0x0BFF,
          isTrue,
          reason: '$name: [tanglish] has forbidden Tamil Unicode character U+${rune.toRadixString(16).toUpperCase()} in "${text.tanglish}"',
        );
      }

      // Assert no formal transliterated Tamil
      final formalTamilRegex = RegExp(
        r'\b(inraiya|inraya|virpanai|kadandha|kadantha|seyal|tharkaaliga|vikka paarkkavum|podhumaana alavu)\b',
        caseSensitive: false,
      );
      expect(
        formalTamilRegex.hasMatch(text.tanglish),
        isFalse,
        reason: '$name: [tanglish] contains formal transliterated Tamil instead of colloquial Latin: "${text.tanglish}"',
      );

      // Western digits 0-9 consistency check
      final enDigits = digitRegex.allMatches(text.en).map((m) => m.group(0)!).toList();
      final taDigits = digitRegex.allMatches(text.ta).map((m) => m.group(0)!).toList();
      final tanglishDigits = digitRegex.allMatches(text.tanglish).map((m) => m.group(0)!).toList();

      expect(
        taDigits,
        equals(enDigits),
        reason: '$name: Numbers in [ta] ($taDigits) must match [en] ($enDigits) in Western digits 0-9',
      );
      expect(
        tanglishDigits,
        equals(enDigits),
        reason: '$name: Numbers in [tanglish] ($tanglishDigits) must match [en] ($enDigits)',
      );

      if (expectedDigits != null) {
        expect(enDigits, equals(expectedDigits), reason: '$name: Expected digits $expectedDigits not matched');
      }
    }

    test('1. Bottom navigation strings pass hygiene', () {
      verifyText('navHome', UiStrings.navHome);
      verifyText('navInventory', UiStrings.navInventory);
      verifyText('navAssistant', UiStrings.navAssistant);
      verifyText('navInsights', UiStrings.navInsights);
      verifyText('navOrders', UiStrings.navOrders);
    });

    test('2. Home screen strings pass hygiene', () {
      verifyText('offlineStore', UiStrings.offlineStore);
      verifyText('newBillButton', UiStrings.newBillButton);
      verifyText('keyMetrics', UiStrings.keyMetrics);
      verifyText('recentTransactions', UiStrings.recentTransactions);
      verifyText('salesTrend7Days', UiStrings.salesTrend7Days, expectedDigits: ['7']);
      verifyText('noTransactionsYet', UiStrings.noTransactionsYet);
      verifyText('statTodaySales', UiStrings.statTodaySales);
      verifyText('statEstimatedProfit', UiStrings.statEstimatedProfit);
      verifyText('statLowStockAlerts', UiStrings.statLowStockAlerts);
      verifyText('statActiveProducts', UiStrings.statActiveProducts);
      verifyText('askStockMind', UiStrings.askStockMind);
      verifyText('ownerGreeting', UiStrings.ownerGreeting('Karthik'));
      verifyText('dailyStorePulse', UiStrings.dailyStorePulse);
      verifyText('totalRevenue', UiStrings.totalRevenue);
      verifyText('vsYesterday', UiStrings.vsYesterday);
      verifyText('thirtyDayRecorded', UiStrings.thirtyDayRecorded, expectedDigits: ['30']);
      verifyText('afterCostExpenses', UiStrings.afterCostExpenses);
      verifyText('totalProducts', UiStrings.totalProducts);
      verifyText('activeInventory', UiStrings.activeInventory);
      verifyText('lowStockProducts', UiStrings.lowStockProducts);
      verifyText('requiresRestocking', UiStrings.requiresRestocking);
      verifyText('allHealthyStock', UiStrings.allHealthyStock);
      verifyText('needRestock', UiStrings.needRestock);
      verifyText('allHealthy', UiStrings.allHealthy);
      verifyText('loadingDashboard', UiStrings.loadingDashboard);
      verifyText('failedToLoadDashboard', UiStrings.failedToLoadDashboard);
    });

    test('3. Inventory strings pass hygiene', () {
      verifyText('inventoryTitle', UiStrings.inventoryTitle);
      verifyText('searchProductHint', UiStrings.searchProductHint);
      verifyText('addProduct', UiStrings.addProduct);
      verifyText('editProduct', UiStrings.editProduct);
      verifyText('productName', UiStrings.productName);
      verifyText('productNameHint', UiStrings.productNameHint);
      verifyText('category', UiStrings.category);
      verifyText('unit', UiStrings.unit);
      verifyText('costPrice', UiStrings.costPrice);
      verifyText('sellingPrice', UiStrings.sellingPrice);
      verifyText('currentStock', UiStrings.currentStock);
      verifyText('safetyStock', UiStrings.safetyStock);
      verifyText('adjustStock', UiStrings.adjustStock);
      verifyText('addStock', UiStrings.addStock);
      verifyText('reduceStock', UiStrings.reduceStock);
      verifyText('saveProduct', UiStrings.saveProduct);
      verifyText('deleteProduct', UiStrings.deleteProduct);
      verifyText('deleteConfirm', UiStrings.deleteConfirm);
      verifyText('allFilter', UiStrings.allFilter);
      verifyText('lowStockFilter', UiStrings.lowStockFilter);
      verifyText('expiringFilter', UiStrings.expiringFilter);
      verifyText('noProductsFound', UiStrings.noProductsFound);
      verifyText('sellingBelowCostWarning', UiStrings.sellingBelowCostWarning);
      verifyText('aliasesLabel', UiStrings.aliasesLabel);
      verifyText('fieldRequired', UiStrings.fieldRequired);
      verifyText('invalidNumber', UiStrings.invalidNumber);
      verifyText('greaterThanZero', UiStrings.greaterThanZero);
      verifyText('deliveryDaysLabel', UiStrings.deliveryDaysLabel);
      verifyText('selectExpiryDate', UiStrings.selectExpiryDate);
      verifyText('noExpiryDate', UiStrings.noExpiryDate);
      verifyText('productNotFound', UiStrings.productNotFound);
      verifyText('resetFilters', UiStrings.resetFilters);
      verifyText('setCount', UiStrings.setCount);
    });

    test('4. Billing and receipt strings pass hygiene', () {
      verifyText('billingTitle', UiStrings.billingTitle);
      verifyText('searchOrVoiceHint', UiStrings.searchOrVoiceHint);
      verifyText('cart', UiStrings.cart);
      verifyText('cartEmpty', UiStrings.cartEmpty);
      verifyText('clearCart', UiStrings.clearCart);
      verifyText('totalAmount', UiStrings.totalAmount);
      verifyText('itemsCount', UiStrings.itemsCount(4), expectedDigits: ['4']);
      verifyText('checkout', UiStrings.checkout);
      verifyText('billSuccess', UiStrings.billSuccess);
      verifyText('receiptTitle', UiStrings.receiptTitle);
      verifyText('billReadySpeech', UiStrings.billReadySpeech(150), expectedDigits: ['150']);
      verifyText('printOrShare', UiStrings.printOrShare);
      verifyText('paymentMode', UiStrings.paymentMode);
      verifyText('cash', UiStrings.cash);
      verifyText('upi', UiStrings.upi);
      verifyText('customDiscount', UiStrings.customDiscount);
      verifyText('subtotal', UiStrings.subtotal);
      verifyText('netTotal', UiStrings.netTotal);
      verifyText('thankYouMessage', UiStrings.thankYouMessage);
      verifyText('newSale', UiStrings.newSale);
    });

    test('5. Insights strings pass hygiene', () {
      verifyText('insightsTitle', UiStrings.insightsTitle);
      verifyText('insightsSubtitle', UiStrings.insightsSubtitle);
      verifyText('explainAll', UiStrings.explainAll);
      verifyText('stopAudio', UiStrings.stopAudio);
      verifyText('bestSellersCardTitle', UiStrings.bestSellersCardTitle);
      verifyText('bestSellersCardSubtitle', UiStrings.bestSellersCardSubtitle);
      verifyText('slowMoversCardTitle', UiStrings.slowMoversCardTitle);
      verifyText('slowMoversCardSubtitle', UiStrings.slowMoversCardSubtitle);
      verifyText('demandForecastCardTitle', UiStrings.demandForecastCardTitle, expectedDigits: ['7']);
      verifyText('demandForecastCardSubtitle', UiStrings.demandForecastCardSubtitle);
      verifyText('salesComparisonCardTitle', UiStrings.salesComparisonCardTitle);
      verifyText('salesComparisonCardSubtitle', UiStrings.salesComparisonCardSubtitle);
      verifyText('topSuggestionsCardTitle', UiStrings.topSuggestionsCardTitle);
      verifyText('topSuggestionsCardSubtitle', UiStrings.topSuggestionsCardSubtitle);
      verifyText('noSalesInPeriod', UiStrings.noSalesInPeriod);
      verifyText('noForecastData', UiStrings.noForecastData);
      verifyText('noSuggestionsAvailable', UiStrings.noSuggestionsAvailable);
      verifyText('days7', UiStrings.days7, expectedDigits: ['7']);
      verifyText('days30', UiStrings.days30, expectedDigits: ['30']);
      verifyText('noSalesThisWeek', UiStrings.noSalesThisWeek);
    });

    test('6. Orders and reports strings pass hygiene', () {
      verifyText('ordersTab', UiStrings.ordersTab);
      verifyText('reportsTab', UiStrings.reportsTab);
      verifyText('createPurchaseDraft', UiStrings.createPurchaseDraft);
      verifyText('draftStatusDraft', UiStrings.draftStatusDraft);
      verifyText('draftStatusApproved', UiStrings.draftStatusApproved);
      verifyText('draftStatusReceived', UiStrings.draftStatusReceived);
      verifyText('draftStatusDiscarded', UiStrings.draftStatusDiscarded);
      verifyText('markReceived', UiStrings.markReceived);
      verifyText('approveDraft', UiStrings.approveDraft);
      verifyText('discardDraft', UiStrings.discardDraft);
      verifyText('noOrdersFound', UiStrings.noOrdersFound);
      verifyText('dailyReport', UiStrings.dailyReport);
      verifyText('monthlyReport', UiStrings.monthlyReport);
      verifyText('today', UiStrings.today);
      verifyText('yesterday', UiStrings.yesterday);
      verifyText('readAloud', UiStrings.readAloud);
      verifyText('stopReadAloud', UiStrings.stopReadAloud);
      verifyText('revenue', UiStrings.revenue);
      verifyText('cogs', UiStrings.cogs);
      verifyText('expenses', UiStrings.expenses);
      verifyText('netProfit', UiStrings.netProfit);
      verifyText('billsCount', UiStrings.billsCount(12), expectedDigits: ['12']);
      verifyText('productsSold', UiStrings.productsSold(45), expectedDigits: ['45']);
      verifyText('addExpense', UiStrings.addExpense);
      verifyText('expenseCategory', UiStrings.expenseCategory);
      verifyText('expenseAmount', UiStrings.expenseAmount);
      verifyText('expenseNote', UiStrings.expenseNote);
      verifyText('deleteExpenseConfirm', UiStrings.deleteExpenseConfirm);
      verifyText('categoryRent', UiStrings.categoryRent);
      verifyText('categoryElectricity', UiStrings.categoryElectricity);
      verifyText('categoryTransport', UiStrings.categoryTransport);
      verifyText('categoryWages', UiStrings.categoryWages);
      verifyText('categoryOther', UiStrings.categoryOther);
      verifyText('reportsTabOrdersReports', UiStrings.reportsTabOrdersReports);
      verifyText('dateLabel', UiStrings.dateLabel);
      verifyText('approveDraftTitle', UiStrings.approveDraftTitle);
      verifyText('approveDraftSuccess', UiStrings.approveDraftSuccess);
      verifyText('approve', UiStrings.approve);
      verifyText('discardDraftTitle', UiStrings.discardDraftTitle);
      verifyText('discardDraftSuccess', UiStrings.discardDraftSuccess);
      verifyText('discard', UiStrings.discard);
      verifyText('markOrderReceivedTitle', UiStrings.markOrderReceivedTitle);
      verifyText('markOrderReceivedSuccess', UiStrings.markOrderReceivedSuccess);
      verifyText('confirmReceived', UiStrings.confirmReceived);
      verifyText('draftNotFound', UiStrings.draftNotFound);
      verifyText('approveDraftButton', UiStrings.approveDraftButton);
      verifyText('markReceivedSimulate', UiStrings.markReceivedSimulate);
    });

    test('7. Status chips strings pass hygiene', () {
      verifyText('statusInStock', UiStrings.statusInStock);
      verifyText('statusLowStock', UiStrings.statusLowStock);
      verifyText('statusOutOfStock', UiStrings.statusOutOfStock);
      verifyText('statusExpired', UiStrings.statusExpired);
      verifyText('statusExpiringInDays', UiStrings.statusExpiringInDays(5), expectedDigits: ['5']);
    });

    test('8. Assistant screen strings pass hygiene', () {
      verifyText('assistantTitle', UiStrings.assistantTitle);
      verifyText('assistantEmptyHint', UiStrings.assistantEmptyHint);
      verifyText('onboardingCmd1', UiStrings.onboardingCmd1);
      verifyText('onboardingCmd2', UiStrings.onboardingCmd2);
      verifyText('onboardingCmd3', UiStrings.onboardingCmd3);
      verifyText('onboardingCmd4', UiStrings.onboardingCmd4);
      verifyText('typeMessageHint', UiStrings.typeMessageHint);
      verifyText('sendButton', UiStrings.sendButton);
      verifyText('clearChat', UiStrings.clearChat);
      verifyText('voiceTest', UiStrings.voiceTest);
      verifyText('missingTamilVoiceTitle', UiStrings.missingTamilVoiceTitle);
      verifyText('installVoiceAction', UiStrings.installVoiceAction);
      verifyText('allowMic', UiStrings.allowMic);
      verifyText('openSettings', UiStrings.openSettings);
      verifyText('installTamilVoiceTitle', UiStrings.installTamilVoiceTitle);
      verifyText('installTamilVoiceDesc', UiStrings.installTamilVoiceDesc);
      verifyText('installTamilVoiceStep1', UiStrings.installTamilVoiceStep1, expectedDigits: ['1']);
      verifyText('installTamilVoiceStep2', UiStrings.installTamilVoiceStep2, expectedDigits: ['2']);
      verifyText('installTamilVoiceStep3', UiStrings.installTamilVoiceStep3, expectedDigits: ['3']);
      verifyText('installTamilVoiceStep4', UiStrings.installTamilVoiceStep4, expectedDigits: ['4', '15']);
      verifyText('ttsVoiceTestTitle', UiStrings.ttsVoiceTestTitle);
      verifyText('ttsVoiceTestPrompt', UiStrings.ttsVoiceTestPrompt);
      verifyText('testEnglish', UiStrings.testEnglish);
      verifyText('testTamil', UiStrings.testTamil);
      verifyText('testTanglish', UiStrings.testTanglish);
    });

    test('9. Settings screen strings pass hygiene', () {
      verifyText('settingsTitle', UiStrings.settingsTitle);
      verifyText('shopProfileSection', UiStrings.shopProfileSection);
      verifyText('shopNameLabel', UiStrings.shopNameLabel);
      verifyText('ownerNameLabel', UiStrings.ownerNameLabel);
      verifyText('languageSection', UiStrings.languageSection);
      verifyText('languageDescription', UiStrings.languageDescription);
      verifyText('appearanceSection', UiStrings.appearanceSection);
      verifyText('themeLight', UiStrings.themeLight);
      verifyText('themeLightDesc', UiStrings.themeLightDesc);
      verifyText('themeDark', UiStrings.themeDark);
      verifyText('themeDarkDesc', UiStrings.themeDarkDesc);
      verifyText('themeSystem', UiStrings.themeSystem);
      verifyText('themeSystemDesc', UiStrings.themeSystemDesc);
      verifyText('voiceSection', UiStrings.voiceSection);
      verifyText('muteVoice', UiStrings.muteVoice);
      verifyText('muteVoiceDesc', UiStrings.muteVoiceDesc);
      verifyText('autoListen', UiStrings.autoListen);
      verifyText('autoListenDesc', UiStrings.autoListenDesc);
      verifyText('speechSpeed', UiStrings.speechSpeed);
      verifyText('speechSpeedSlow', UiStrings.speechSpeedSlow);
      verifyText('speechSpeedNormal', UiStrings.speechSpeedNormal);
      verifyText('speechSpeedFast', UiStrings.speechSpeedFast);
      verifyText('tamilVoiceStatus', UiStrings.tamilVoiceStatus);
      verifyText('voiceInstalled', UiStrings.voiceInstalled);
      verifyText('voiceMissing', UiStrings.voiceMissing);
      verifyText('openTtsSettings', UiStrings.openTtsSettings);
      verifyText('voiceTestDesc', UiStrings.voiceTestDesc, expectedDigits: ['3']);
      verifyText('aiSection', UiStrings.aiSection);
      verifyText('aiStatusEnabled', UiStrings.aiStatusEnabled);
      verifyText('aiStatusDisabled', UiStrings.aiStatusDisabled);
      verifyText('aiSettingsLink', UiStrings.aiSettingsLink);
      verifyText('dataSection', UiStrings.dataSection);
      verifyText('resetDemoData', UiStrings.resetDemoData);
      verifyText('resetDemoConfirm', UiStrings.resetDemoConfirm);
      verifyText('resetDemoDesc', UiStrings.resetDemoDesc, expectedDigits: ['15', '30']);
      verifyText('reloadTodaySales', UiStrings.reloadTodaySales);
      verifyText('reloadTodayDesc', UiStrings.reloadTodayDesc);
      verifyText('aboutSection', UiStrings.aboutSection);
      verifyText('appVersion', UiStrings.appVersion, expectedDigits: ['1', '0', '0']);
      verifyText('demoSubtitle', UiStrings.demoSubtitle);
      verifyText('offlineSafeDesc', UiStrings.offlineSafeDesc, expectedDigits: ['100']);
      verifyText('offlineNote', UiStrings.offlineNote, expectedDigits: ['100']);
      verifyText('privacySafeDesc', UiStrings.privacySafeDesc);
      verifyText('privacyNote', UiStrings.privacyNote);
      verifyText('resetDemoSuccess', UiStrings.resetDemoSuccess);
      verifyText('reloadTodaySuccess', UiStrings.reloadTodaySuccess);
    });

    test('10. Common action strings pass hygiene', () {
      verifyText('confirm', UiStrings.confirm);
      verifyText('cancel', UiStrings.cancel);
      verifyText('save', UiStrings.save);
      verifyText('delete', UiStrings.delete);
      verifyText('close', UiStrings.close);
      verifyText('retry', UiStrings.retry);
      verifyText('loading', UiStrings.loading);
      verifyText('errorGeneric', UiStrings.errorGeneric);
      verifyText('success', UiStrings.success);
    });
  });
}
