import '../../voice/voice_models.dart';

/// Central catalog of trilingual response templates across English,
/// spoken Tamil (Tamil script), and Tanglish (Latin letters).
///
/// Rules:
/// 1. [en]: English prose, Western digits 0-9.
/// 2. [ta]: Spoken colloquial Tamil script, Western digits 0-9 (no Tamil numerals).
/// 3. [tanglish]: Tamil in Latin script, Western digits 0-9.
/// 4. Product names remain exact and unchanged across all variants.
class AssistantStrings {
  // =========================================================================
  // 1. GENERAL, NAVIGATION & FALLBACKS
  // =========================================================================

  static LocalizedText emptyInput() => const LocalizedText(
        en: 'Please tell me what you need.',
        ta: 'என்ன பண்ணனும்னு சொல்லுங்க.',
        tanglish: 'Enna pannanum nu sollunga.',
      );

  static LocalizedText actionCancelled() => const LocalizedText(
        en: 'Action cancelled. What else would you like to do?',
        ta: 'செயல் ரத்து செய்யப்பட்டது. வேற என்ன பண்ணனும்?',
        tanglish: 'Action cancel panniten. Vera enna pannanum?',
      );

  static LocalizedText cancelledShort() => const LocalizedText(
        en: 'Cancelled. What should I do?',
        ta: 'ரத்து பண்ணியாச்சு. என்ன பண்ணனும்?',
        tanglish: 'Cancelled. Enna pannanum?',
      );

  static LocalizedText noPendingActions() => const LocalizedText(
        en: 'There are no pending actions to confirm.',
        ta: 'உறுதிப்படுத்த காத்திருக்கும் செயல்கள் எதுவும் இல்லை.',
        tanglish: 'Confirm panna pending actions edhuvum illa.',
      );

  static LocalizedText readyDone() => const LocalizedText(
        en: 'Done!',
        ta: 'முடிந்தது!',
        tanglish: 'Done!',
      );

  static LocalizedText actionFailed(String error) => LocalizedText(
        en: 'Action failed: $error',
        ta: 'செயல் தோல்வி அடைந்தது: $error',
        tanglish: 'Action panna mudiyala: $error',
      );

  static LocalizedText createBillOpening() => const LocalizedText(
        en: 'Opening billing screen.',
        ta: 'பில்லிங் பக்கத்தை திறக்கிறேன்.',
        tanglish: 'Billing screen open panren.',
      );

  static LocalizedText help() => const LocalizedText(
        en: 'StockMind voice commands:\n'
            '• "10 sugar sold" (record sale)\n'
            '• "Add 50 kg rice" (stock addition)\n'
            '• "Today sales" (daily collection)\n'
            '• "Low stock items" (shortage alert)\n'
            '• "What to order" (supplier reorder)\n'
            '• "Purchase draft ready"',
        ta: 'StockMind குரல் கட்டளைகள்:\n'
            '• "10 sugar வித்தேன்" (விற்பனை பதிவு)\n'
            '• "50 kg rice சேர்" (ஸ்டாக் சேர்த்தல்)\n'
            '• "இன்னிக்கு விற்பனை" (விற்பனை விபரம்)\n'
            '• "குறைந்த ஸ்டாக்" (ஸ்டாக் எச்சரிக்கை)\n'
            '• "என்ன ஆர்டர் பண்ணனும்" (ஆர்டர் விபரம்)\n'
            '• "டிராஃப்ட் ரெடி பண்ணு"',
        tanglish: 'StockMind voice commands:\n'
            '• "10 sugar vitten" (record sale)\n'
            '• "Add 50 kg rice" (stock addition)\n'
            '• "Today sales" (daily collection)\n'
            '• "Low stock items" (shortage alert)\n'
            '• "What to order" (supplier reorder)\n'
            '• "Purchase draft ready pannu"',
      );

  static LocalizedText unknown() => const LocalizedText(
        en: 'Could not understand. You can say "today sales", "low stock", or "sold 10 sugar".',
        ta: 'புரியவில்லை. "இன்னிக்கு விற்பனை", "குறைந்த ஸ்டாக்", அல்லது "10 sugar வித்தேன்" என்று சொல்லலாம்.',
        tanglish: 'Puriyala. Neenga "today sales", "low stock", or "10 sugar packets vitten" nu solla mudiyum.',
      );

  // =========================================================================
  // 2. CLARIFICATIONS & AMBIGUITY
  // =========================================================================

  static LocalizedText whichProductAmbiguity(String product1, String product2) => LocalizedText(
        en: 'Which product? $product1 or $product2?',
        ta: 'எந்த பொருள்? $product1 ஆ, இல்லை $product2 ஆ?',
        tanglish: 'Edhu product? $product1-a, illa $product2-a?',
      );

  static LocalizedText whatProductToSell() => const LocalizedText(
        en: 'Which product was sold? (e.g. Sugar, Rice)',
        ta: 'எந்த பொருள் விற்றது என்று சொல்லுங்க? (எ.கா. Sugar, Rice)',
        tanglish: 'Endha product sell pannanu sollunga? (e.g. Sugar, Rice)',
      );

  static LocalizedText whatQuantityToSell(String productName, String unit) => LocalizedText(
        en: 'How much $productName was sold? (e.g. 5 $unit)',
        ta: '$productName எவ்வளவு விற்றது என்று சொல்லுங்க? (எ.கா. 5 $unit)',
        tanglish: '$productName evlo quantity sell aachu nu sollunga? (e.g. 5 $unit)',
      );

  static LocalizedText whatProductToAddStock() => const LocalizedText(
        en: 'Which product should stock be added to? (e.g. Rice, Oil)',
        ta: 'எந்த பொருளுக்கு ஸ்டாக் சேர்க்க வேண்டும்? (எ.கா. Rice, Oil)',
        tanglish: 'Endha product-ku stock add pannanum? (e.g. Rice, Oil)',
      );

  static LocalizedText whatQuantityToAddStock(String productName, String unit) => LocalizedText(
        en: 'How much $productName arrived? (e.g. 50 $unit)',
        ta: '$productName எவ்வளவு வந்தது? (எ.கா. 50 $unit)',
        tanglish: '$productName evlo quantity vandhuchu? (e.g. 50 $unit)',
      );

  static LocalizedText whatProductToUpdateStock() => const LocalizedText(
        en: 'Which product stock should be updated?',
        ta: 'எந்த பொருளின் ஸ்டாக் மாற்ற வேண்டும்?',
        tanglish: 'Endha product stock maathanum nu sollunga.',
      );

  static LocalizedText whatNewStockValue(String productName) => LocalizedText(
        en: 'What is the new stock value for $productName?',
        ta: '$productName புதிய ஸ்டாக் அளவு எவ்வளவு?',
        tanglish: '$productName new stock value evlo?',
      );

  static LocalizedText whichProductStockToCheck() => const LocalizedText(
        en: 'Which product stock would you like to check?',
        ta: 'எந்த பொருளின் ஸ்டாக் பார்க்க வேண்டும்?',
        tanglish: 'Endha product stock paakanum nu sollunga.',
      );

  // =========================================================================
  // 3. ACTION CONFIRMATIONS
  // =========================================================================

  static LocalizedText recordSaleConfirm(String productName, int quantity, String unit) => LocalizedText(
        en: 'Record sale of $quantity $unit $productName?',
        ta: '$quantity $unit $productName விற்பனை பதிவு செய்யவா?',
        tanglish: '$quantity $unit $productName sale record pannava?',
      );

  static LocalizedText addStockConfirm(String productName, int quantity, String unit) => LocalizedText(
        en: 'Add $quantity $unit stock to $productName?',
        ta: '$productName பொருளுக்கு $quantity $unit ஸ்டாக் சேர்க்கவா?',
        tanglish: '$quantity $unit $productName stock add pannava?',
      );

  static LocalizedText updateStockConfirm(String productName, int quantity, String unit) => LocalizedText(
        en: 'Set $productName stock to $quantity $unit?',
        ta: '$productName ஸ்டாக் $quantity $unit என்று மாற்றவா?',
        tanglish: '$productName stock $quantity $unit nu set pannava?',
      );

  static LocalizedText genericConfirm() => const LocalizedText(
        en: 'Please confirm this action?',
        ta: 'இதை உறுதிப்படுத்தவா?',
        tanglish: 'Confirm pannava?',
      );

  // =========================================================================
  // 4. ACTION EXECUTION & STOCK VALIDATION
  // =========================================================================

  static LocalizedText insufficientStock(String productName, int stock, int quantity, String unit) => LocalizedText(
        en: '$productName stock is only $stock $unit. Cannot sell $quantity $unit.',
        ta: '$productName ஸ்டாக் $stock $unit தான் இருக்கு. $quantity $unit விற்க முடியாது.',
        tanglish: '$productName stock $stock $unit dhaan irukku. $quantity $unit sell panna mudiyadhu.',
      );

  static LocalizedText saleRecorded(String productName, int quantity, String unit, int balanceStock) => LocalizedText(
        en: 'Done! Recorded sale of $quantity $unit $productName. Balance stock: $balanceStock $unit.',
        ta: 'சரி! $quantity $unit $productName விற்பனை பதிவானது. மீதமுள்ள ஸ்டாக்: $balanceStock $unit.',
        tanglish: 'Done! $productName $quantity $unit sale record aayiduchu. Balance stock: $balanceStock $unit.',
      );

  static LocalizedText stockAdded(String productName, int quantity, String unit, int totalStock) => LocalizedText(
        en: 'Done! Added $quantity $unit stock to $productName. Total stock: $totalStock $unit.',
        ta: 'சரி! $productName பொருளுக்கு $quantity $unit ஸ்டாக் சேர்த்தாச்சு. மொத்த ஸ்டாக்: $totalStock $unit.',
        tanglish: 'Done! $productName-ku $quantity $unit stock serthachu. Total stock: $totalStock $unit.',
      );

  static LocalizedText stockUpdated(String productName, int quantity, String unit) => LocalizedText(
        en: 'Done! Updated $productName stock to $quantity $unit.',
        ta: 'சரி! $productName ஸ்டாக் $quantity $unit என மாற்றப்பட்டது.',
        tanglish: 'Done! $productName stock $quantity $unit nu update panniyachu.',
      );

  // =========================================================================
  // 5. PURCHASE DRAFTS
  // =========================================================================

  static LocalizedText createDraftConfirm(String topNames, int totalCost) => LocalizedText(
        en: 'Draft ready for $topNames. Total ₹$totalCost. Approve now?',
        ta: '$topNames பொருட்களுக்கு டிராஃப்ட் தயார். மொத்தம் ₹$totalCost. இப்போது அங்கீகரிக்கவா?',
        tanglish: '$topNames-ku draft ready. Total ₹$totalCost rupees. Approve pannava?',
      );

  static LocalizedText noReorderNeeded() => const LocalizedText(
        en: 'All products are above safety stock. No reorder needed right now.',
        ta: 'எல்லா பொருட்களும் பாதுகாப்பு அளவுக்கு மேல் உள்ளது. இப்போதைக்கு மறுஆர்டர் தேவையில்லை.',
        tanglish: 'Ella products-um safety stock-ku mela irukku. Reorder theva illa.',
      );

  static LocalizedText approveDraftConfirm(int draftId) => LocalizedText(
        en: 'Approve Draft #$draftId?',
        ta: 'டிராஃப்ட் #$draftId அங்கீகரிக்கவா?',
        tanglish: 'Draft #$draftId approve pannava?',
      );

  static LocalizedText draftApproved(int draftId) => LocalizedText(
        en: 'Draft #$draftId approved! View it in the Orders tab.',
        ta: 'டிராஃப்ட் #$draftId அங்கீகரிக்கப்பட்டது! ஆர்டர்கள் பகுதியில் பார்க்கலாம்.',
        tanglish: 'Draft #$draftId approved! Orders tab-la paakkalam.',
      );

  static LocalizedText draftSaved() => const LocalizedText(
        en: 'Okay, saved as draft. You can view it in the Orders tab.',
        ta: 'சரி, டிராஃப்ட் சேமிக்கப்பட்டது. ஆர்டர்கள் பகுதியில் பார்க்கலாம்.',
        tanglish: 'Sari, draft save pannitten. Orders tab-la paakkalam.',
      );

  static LocalizedText noPendingDraftToApprove() => const LocalizedText(
        en: 'No pending drafts to approve. Say "create draft" to generate one.',
        ta: 'அங்கீகரிக்க காத்திருக்கும் டிராஃப்ட் எதுவும் இல்லை. புதியது உருவாக்க "create draft" என்று சொல்லவும்.',
        tanglish: 'Approve panna pending draft edhuvum illa. "Create draft" nu solli pudhu draft create pannalam.',
      );

  static LocalizedText discardDraftConfirm(int draftId) => LocalizedText(
        en: 'Discard Draft #$draftId?',
        ta: 'டிராஃப்ட் #$draftId நீக்கவா?',
        tanglish: 'Draft #$draftId discard pannava?',
      );

  static LocalizedText draftDiscarded(int draftId) => LocalizedText(
        en: 'Draft #$draftId has been discarded.',
        ta: 'டிராஃப்ட் #$draftId நீக்கப்பட்டது.',
        tanglish: 'Draft #$draftId discard panniyachu.',
      );

  static LocalizedText draftKept() => const LocalizedText(
        en: 'Okay, kept the draft unchanged.',
        ta: 'சரி, டிராஃப்ட் அப்படியே வைக்கப்பட்டது.',
        tanglish: 'Sari, draft apdiye irukku.',
      );

  static LocalizedText noDraftToDiscard() => const LocalizedText(
        en: 'No drafts found to discard.',
        ta: 'நீக்குவதற்கு டிராஃப்ட் எதுவும் இல்லை.',
        tanglish: 'Discard panna draft edhuvum illa.',
      );

  // =========================================================================
  // 6. SALES, PROFIT & ANALYTICS QUERIES
  // =========================================================================

  static LocalizedText todaySalesDiffHigher(int todayTotal, int percentDiff) => LocalizedText(
        en: "Today's sales are ₹$todayTotal. $percentDiff% higher than yesterday.",
        ta: 'இன்னிக்கு விற்பனை ₹$todayTotal. நேத்தை விட $percentDiff% அதிகம்.',
        tanglish: 'Innaiku sales ₹$todayTotal. Nethu vida $percentDiff% adhigam.',
      );

  static LocalizedText todaySalesDiffLower(int todayTotal, int percentDiff) => LocalizedText(
        en: "Today's sales are ₹$todayTotal. $percentDiff% lower than yesterday.",
        ta: 'இன்னிக்கு விற்பனை ₹$todayTotal. நேத்தை விட $percentDiff% குறைவு.',
        tanglish: 'Innaiku sales ₹$todayTotal. Nethu vida $percentDiff% kammi.',
      );

  static LocalizedText todaySalesNoYesterday(int todayTotal) => LocalizedText(
        en: "Today's sales are ₹$todayTotal.",
        ta: 'இன்னிக்கு விற்பனை ₹$todayTotal.',
        tanglish: 'Innaiku sales ₹$todayTotal.',
      );

  static LocalizedText monthlyProfit(int profit, int revenue, int expenses) => LocalizedText(
        en: 'This month estimated profit is ₹$profit. (Sales ₹$revenue, Expenses ₹$expenses).',
        ta: 'இந்த மாத உத்தேச லாபம் ₹$profit. (விற்பனை ₹$revenue, செலவுகள் ₹$expenses).',
        tanglish: 'Indha maasam estimated profit ₹$profit. (Sales ₹$revenue, Expenses ₹$expenses).',
      );

  static LocalizedText bestSeller(String productName, int units, int revenue) => LocalizedText(
        en: 'Top seller: $productName ($units units, ₹$revenue).',
        ta: 'அதிக விற்பனையான பொருள்: $productName ($units எண்ணிக்கை, ₹$revenue).',
        tanglish: 'Top seller: $productName ($units units, ₹$revenue).',
      );

  static LocalizedText noBestSellers() => const LocalizedText(
        en: 'No sales history recorded yet.',
        ta: 'விற்பனை வரலாறு எதுவும் இதுவரை பதிவாகவில்லை.',
        tanglish: 'Sales history edhuvum illa.',
      );

  static LocalizedText slowMovers(String topSlow) => LocalizedText(
        en: 'Slow moving items: $topSlow.',
        ta: 'மெதுவாக விற்கும் பொருட்கள்: $topSlow.',
        tanglish: 'Slow moving items: $topSlow.',
      );

  static LocalizedText noSlowMovers() => const LocalizedText(
        en: 'No slow moving items. All products are selling well.',
        ta: 'மெதுவாக விற்கும் பொருட்கள் எதுவும் இல்லை. எல்லா பொருட்களும் நன்றாக விற்கின்றன.',
        tanglish: 'Slow moving items edhuvum illa. Ella products-um nalla sell aagudhu.',
      );

  static LocalizedText lowStock(int count, String items) => LocalizedText(
        en: '$count products are low on stock: $items.',
        ta: '$count பொருட்கள் குறைந்த ஸ்டாக்கில் உள்ளன: $items.',
        tanglish: '$count products low stock-la irukku: $items.',
      );

  static LocalizedText noLowStock() => const LocalizedText(
        en: 'No low stock items. All inventory levels are safe.',
        ta: 'குறைந்த ஸ்டாக் பொருட்கள் எதுவும் இல்லை. ஸ்டாக் பாதுகாப்பாக உள்ளது.',
        tanglish: 'Low stock items edhuvum illa. Stock safe-a irukku.',
      );

  static LocalizedText expiringProducts(int count, String topName, int days) => LocalizedText(
        en: '$count items expiring soon: $topName (expires in $days days).',
        ta: '$count பொருட்கள் விரைவில் காலாவதியாகின்றன: $topName ($days நாட்களில் காலாவதி).',
        tanglish: '$count items seekiram expire aagudhu: $topName ($days days-la expiry).',
      );

  static LocalizedText noExpiringProducts(int days) => LocalizedText(
        en: 'No products expiring in the next $days days.',
        ta: 'அடுத்த $days நாட்களில் காலாவதியாகும் பொருட்கள் எதுவும் இல்லை.',
        tanglish: 'Adutha $days days-la expire aaga pora items edhuvum illa.',
      );

  static LocalizedText whatToOrder(String topOrders) => LocalizedText(
        en: 'Items to order: $topOrders.',
        ta: 'ஆர்டர் செய்ய வேண்டிய பொருட்கள்: $topOrders.',
        tanglish: 'Order panna vendiya items: $topOrders.',
      );

  static LocalizedText salesTip(String title, String explanation) => LocalizedText(
        en: 'Sales tip: $title. $explanation',
        ta: 'விற்பனை குறிப்பு: $title. $explanation',
        tanglish: 'Sales tip: $title. $explanation',
      );

  static LocalizedText defaultSalesTip() => const LocalizedText(
        en: 'To boost sales: keep fast-moving items always in stock.',
        ta: 'விற்பனையை அதிகரிக்க: வேகமாக விற்கும் பொருட்களை எப்போதும் ஸ்டாக்கில் வைத்திருக்கவும்.',
        tanglish: 'Sales increase panna: Fast moving products stock eppovum maintain pannunga.',
      );

  static LocalizedText dailyReportSummary(int revenue, int profit, int lowStockCount) => LocalizedText(
        en: 'Today summary: Sales ₹$revenue, Estimated profit ₹$profit, $lowStockCount low stock alerts.',
        ta: 'இன்றைய சுருக்கம்: விற்பனை ₹$revenue, உத்தேச லாபம் ₹$profit, $lowStockCount குறைந்த ஸ்டாக் எச்சரிக்கைகள்.',
        tanglish: 'Today summary: Sales ₹$revenue, Estimated profit ₹$profit, $lowStockCount low stock alerts.',
      );

  static LocalizedText productStockDetails(String productName, int stock, String unit, int safetyStock) => LocalizedText(
        en: '$productName: stock is $stock $unit. (Safety stock: $safetyStock).',
        ta: '$productName: ஸ்டாக் $stock $unit உள்ளது. (பாதுகாப்பு ஸ்டாக்: $safetyStock).',
        tanglish: '$productName: stock $stock $unit irukku. (Safety stock: $safetyStock).',
      );

  // =========================================================================
  // 7. DOMAIN EXPLANATIONS (REORDER, DISCOUNT, DEMAND, EXPIRY, COMPARISON)
  // =========================================================================

  static LocalizedText reorderUrgent(String product, int stock, int avg, int safetyStock) => LocalizedText(
        en: '$product: stock $stock, daily sales $avg, below safety stock $safetyStock. Order today!',
        ta: '$product: ஸ்டாக் $stock, தினசரி விற்பனை $avg, பாதுகாப்பு அளவு $safetyStock கீழே உள்ளது. இன்றே ஆர்டர் செய்யவும்!',
        tanglish: '$product: stock $stock, daily average $avg, safety stock $safetyStock. Innaike reorder pannunga!',
      );

  static LocalizedText reorderSoon(String product, int stock, int avg, int deliveryDays) => LocalizedText(
        en: '$product: stock $stock, daily sales $avg, delivery takes $deliveryDays days. Order tomorrow.',
        ta: '$product: ஸ்டாக் $stock, தினசரி விற்பனை $avg, டெலிவரிக்கு $deliveryDays நாட்கள் ஆகும். நாளை ஆர்டர் செய்யவும்.',
        tanglish: '$product: stock $stock, daily average $avg, supplier delivery $deliveryDays days. Naalaiku reorder pannunga.',
      );

  static LocalizedText reorderSafe(String product, int stock, String unit) => LocalizedText(
        en: '$product: stock level is adequate ($stock $unit).',
        ta: '$product: ஸ்டாக் போதுமான அளவு உள்ளது ($stock $unit).',
        tanglish: '$product: Stock podhumaana alavu irukku ($stock $unit).',
      );

  static LocalizedText reorderBatchSafe() => const LocalizedText(
        en: 'All products are at safe stock levels. No reorder required.',
        ta: 'எல்லா பொருட்களும் பாதுகாப்பான ஸ்டாக் அளவில் உள்ளன. இப்போதைக்கு மறுஆர்டர் தேவையில்லை.',
        tanglish: 'Ella products-um safe stock level-la irukku. Ippo reorder theva illa.',
      );

  static LocalizedText reorderBatchSummary(int urgentCount, int soonCount, int totalCost) => LocalizedText(
        en: '$urgentCount products need urgent reorder, $soonCount products needed soon. Total estimated cost: ₹$totalCost.',
        ta: '$urgentCount பொருட்கள் உடனடியாக ஆர்டர் செய்ய வேண்டும், $soonCount பொருட்கள் விரைவில் தேவை. மொத்த உத்தேச செலவு: ₹$totalCost.',
        tanglish: '$urgentCount products udane reorder theva, $soonCount products seekiram theva. Total estimated cost: ₹$totalCost.',
      );

  static LocalizedText discountSafe(String product, int discountPct, int currentPrice, int discountedPrice, int marginPct) => LocalizedText(
        en: 'Offer $discountPct% discount on $product (₹$currentPrice to ₹$discountedPrice). Margin remains healthy at $marginPct%.',
        ta: '$product பொருளுக்கு $discountPct% தள்ளுபடி கொடுக்கலாம் (₹$currentPrice முதல் ₹$discountedPrice வரை). லாபம் $marginPct% பாதுகாப்பாக இருக்கும்.',
        tanglish: '$product-ku $discountPct% discount safe (₹$currentPrice-la irundhu ₹$discountedPrice). Margin $marginPct% safe-a irukkum.',
      );

  static LocalizedText discountUnsafe(String product, int maxSafeDiscount, int currentPrice, int minPrice) => LocalizedText(
        en: '$product margin is too low. Max safe discount is $maxSafeDiscount% (current ₹$currentPrice, min price ₹$minPrice).',
        ta: '$product லாப வரம்பு மிக குறைவு. அதிகபட்ச தள்ளுபடி $maxSafeDiscount% (தற்போதைய ₹$currentPrice, குறைந்தபட்ச விலை ₹$minPrice).',
        tanglish: '$product margin romba kammi. Max $maxSafeDiscount% discount dhaan safe (current ₹$currentPrice, min price ₹$minPrice).',
      );

  static LocalizedText demandForecast(String product, int forecastUnits, String unit, int trendPercent) => LocalizedText(
        en: '$product: In the next 7 days, approx $forecastUnits $unit needed. Demand trend: $trendPercent%.',
        ta: '$product: அடுத்த 7 நாட்களில் சுமார் $forecastUnits $unit தேவைப்படும். தேவை போக்கு: $trendPercent%.',
        tanglish: '$product: Next 7 days-la approx $forecastUnits $unit theva padum. Demand trend: $trendPercent%.',
      );

  static LocalizedText expiredProductAlert(String product) => LocalizedText(
        en: '$product is expired! Remove from shelf immediately.',
        ta: '$product காலாவதியாகிவிட்டது! உடனடியாக அடுக்கில் இருந்து அகற்றவும்.',
        tanglish: '$product expire aayiduchu! Shelf-la irundhu udane eduthurunga.',
      );

  static LocalizedText expiringProductAlert(String product, int daysLeft) => LocalizedText(
        en: '$product expires in $daysLeft days! Place on front shelf with a discount.',
        ta: '$product இன்னும் $daysLeft நாட்களில் காலாவதியாகும்! முன் வரிசையில் வைத்து தள்ளுபடியில் விற்கவும்.',
        tanglish: '$product innum $daysLeft naal-la expire aagum! Front shelf-la vachu clearance discount pottu vikka paarkkavum.',
      );

  static LocalizedText salesComparisonUp(String periodName, int current, String prevPeriodName, int diff, int percent) => LocalizedText(
        en: '$periodName sales ₹$current, which is ₹$diff ($percent%) higher than $prevPeriodName.',
        ta: '$periodName விற்பனை ₹$current, $prevPeriodName விட ₹$diff ($percent%) அதிகம்.',
        tanglish: '$periodName sales ₹$current. $prevPeriodName vida ₹$diff ($percent%) adhigam.',
      );

  static LocalizedText salesComparisonDown(String periodName, int current, String prevPeriodName, int diff, int percent) => LocalizedText(
        en: '$periodName sales ₹$current, which is ₹$diff ($percent%) lower than $prevPeriodName.',
        ta: '$periodName விற்பனை ₹$current, $prevPeriodName விட ₹$diff ($percent%) குறைவு.',
        tanglish: '$periodName sales ₹$current. $prevPeriodName vida ₹$diff ($percent%) kammi.',
      );

  static LocalizedText salesComparisonNeutral(String periodName, int current, String prevPeriodName) => LocalizedText(
        en: '$periodName sales are ₹$current, equal to $prevPeriodName.',
        ta: '$periodName விற்பனை ₹$current, $prevPeriodName அளவுக்கு சமமாக உள்ளது.',
        tanglish: '$periodName sales ₹$current. $prevPeriodName alave irukku.',
      );

  static LocalizedText dailyReportExplanation(int revenue, int profit, int billsCount, int lowStockCount) => LocalizedText(
        en: 'Revenue ₹$revenue, Estimated profit ₹$profit across $billsCount bills with $lowStockCount low stock alerts.',
        ta: 'விற்பனை ₹$revenue, உத்தேச லாபம் ₹$profit, $billsCount பில்கள் மற்றும் $lowStockCount குறைந்த ஸ்டாக் எச்சரிக்கைகள்.',
        tanglish: 'Sales ₹$revenue, Profit ₹$profit, $billsCount bills, $lowStockCount low stock alerts.',
      );

  static LocalizedText monthlyReportExplanation(String monthName, int year, int revenue, int cogs, int expenses, int profit) => LocalizedText(
        en: '$monthName $year Report: Revenue ₹$revenue, COGS ₹$cogs, Expenses ₹$expenses, Profit ₹$profit.',
        ta: '$monthName $year அறிக்கை: வருமானம் ₹$revenue, கொள்முதல் செலவு ₹$cogs, செலவுகள் ₹$expenses, லாபம் ₹$profit.',
        tanglish: '$monthName $year Report: Revenue ₹$revenue, COGS ₹$cogs, Expenses ₹$expenses, Profit ₹$profit.',
      );

  static LocalizedText salesTrendExplanation(int total, int avgDaily) => LocalizedText(
        en: '7-day sales trend: Total ₹$total, daily average ₹$avgDaily.',
        ta: '7 நாள் விற்பனை போக்கு: மொத்தம் ₹$total, தினசரி சராசரி ₹$avgDaily.',
        tanglish: '7-day sales trend: Total ₹$total, daily average ₹$avgDaily.',
      );

  static LocalizedText bestSellersExplanation(int count, int days) => LocalizedText(
        en: 'In the last $days days, top $count best selling products.',
        ta: 'கடந்த $days நாட்களில் அதிகம் விற்பனையான $count சிறந்த பொருட்கள்.',
        tanglish: 'Kadandha $days days-la top $count best selling products.',
      );

  // =========================================================================
  // 8. ACTION BUTTON LABELS & CHIPS
  // =========================================================================

  static LocalizedText buttonYes() => const LocalizedText(
        en: 'Yes',
        ta: 'ஆம்',
        tanglish: 'Aama',
      );

  static LocalizedText buttonNo() => const LocalizedText(
        en: 'No',
        ta: 'இல்லை',
        tanglish: 'Venaam',
      );

  static LocalizedText buttonApprove() => const LocalizedText(
        en: 'Approve',
        ta: 'அனுமதி',
        tanglish: 'Approve',
      );

  static LocalizedText buttonLeaveDraft() => const LocalizedText(
        en: 'Leave as Draft',
        ta: 'டிராஃப்ட் ஆக வைக்கவும்',
        tanglish: 'Draft-ah vai',
      );

  static LocalizedText buttonDiscard() => const LocalizedText(
        en: 'Discard',
        ta: 'நீக்கு',
        tanglish: 'Discard',
      );

  static LocalizedText buttonDraftOrder() => const LocalizedText(
        en: 'Draft Order',
        ta: 'டிராஃப்ட் ஆர்டர்',
        tanglish: 'Draft Order Podu',
      );

  static LocalizedText buttonCancel() => const LocalizedText(
        en: 'Cancel',
        ta: 'ரத்து',
        tanglish: 'Cancel',
      );

  /// Dynamic suggestion chips tailored by language.
  static List<String> suggestionChips(AppLanguage language) {
    switch (language) {
      case AppLanguage.english:
        return const [
          'Today sales',
          'Low stock items',
          'What to order',
          'This month profit',
          'Best sellers',
          'Create a bill',
        ];
      case AppLanguage.tamil:
        return const [
          'இன்னிக்கு விற்பனை',
          'குறைந்த ஸ்டாக்',
          'என்ன ஆர்டர் பண்ணனும்',
          'இந்த மாத லாபம்',
          'அதிக விற்பனை',
          'பில் போடு',
        ];
      case AppLanguage.tanglish:
        return const [
          'Today sales',
          'Low stock items',
          'What to order',
          'Indha month profit',
          'Best sellers',
          'Purchase draft ready pannu',
        ];
    }
  }
}
