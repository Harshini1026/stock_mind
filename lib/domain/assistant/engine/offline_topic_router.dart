import 'dart:math';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/reorder_service.dart';
import '../../voice/voice_models.dart';
import '../nlp/product_matcher.dart';
import 'rule_based_assistant_engine.dart';
import 'tts_text_helper.dart';

enum ShopTopic {
  sales,
  profitOrLoss,
  productSummary,
  lowStock,
  expiring,
  bestSellers,
  slowMovers,
  whatToOrder,
  report,
  expenses,
  billing,
  unknown,
}

/// OfflineTopicRouter routes any open, unrecognized, or fallback speech utterance
/// to the most appropriate business topic without dead ends.
class OfflineTopicRouter {
  final ProductRepository productRepository;
  final SalesRepository salesRepository;
  final ExpenseRepository expenseRepository;
  final AnalyticsService analyticsService;
  final ReorderService reorderService;
  final RuleBasedAssistantEngine ruleEngine;

  const OfflineTopicRouter({
    required this.productRepository,
    required this.salesRepository,
    required this.expenseRepository,
    required this.ruleEngine,
    this.analyticsService = const AnalyticsService(),
    this.reorderService = const ReorderService(),
  });

  /// Evaluates and handles [text] offline.
  Future<AssistantReply> route(
    String text, {
    required VoiceLanguage language,
  }) async {
    final clean = text.trim();
    final lower = clean.toLowerCase();
    final products = await productRepository.getAllProducts();

    // 1. Check for single product name or product match
    final matcher = ProductMatcher(products);
    final matchResult = matcher.match(clean);
    final matchScore = matchResult.candidates.isNotEmpty ? matchResult.candidates.first.score : 0.0;
    final isJustProduct = matchResult.hasMatch &&
        matchScore >= 0.82 &&
        (clean.split(RegExp(r'\s+')).length <= 4 ||
            _hasProductQueryKeywords(lower));

    // 2. Score topics
    final scores = _scoreTopics(lower, isJustProduct);
    final topTopic = scores.entries.reduce((a, b) => a.value >= b.value ? a : b);

    // 3. If confidence is too low, return 3 "Did you mean" chips
    if (topTopic.value < 0.25) {
      return _buildDidYouMeanReply(language);
    }

    // 4. Handle best matching topic
    switch (topTopic.key) {
      case ShopTopic.productSummary:
        if (matchResult.hasMatch && matchResult.bestMatch != null) {
          return _buildProductSummary(matchResult.bestMatch!, language, products);
        }
        return _buildDidYouMeanReply(language);

      case ShopTopic.sales:
        return _handleSalesTopic(clean, language);

      case ShopTopic.profitOrLoss:
        return _handleProfitTopic(clean, language);

      case ShopTopic.lowStock:
        return _handleLowStockTopic(language);

      case ShopTopic.expiring:
        return _handleExpiringTopic(language);

      case ShopTopic.bestSellers:
        return _handleBestSellersTopic(language);

      case ShopTopic.slowMovers:
        return _handleSlowMoversTopic(language);

      case ShopTopic.whatToOrder:
        return _handleWhatToOrderTopic(language);

      case ShopTopic.report:
        return _handleReportTopic(language);

      case ShopTopic.expenses:
        return _handleExpensesTopic(language);

      case ShopTopic.billing:
        return _handleBillingTopic(language);

      case ShopTopic.unknown:
        return _buildDidYouMeanReply(language);
    }
  }

  Map<ShopTopic, double> _scoreTopics(String lower, bool isProductMatched) {
    final scores = <ShopTopic, double>{
      ShopTopic.sales: 0.0,
      ShopTopic.profitOrLoss: 0.0,
      ShopTopic.productSummary: isProductMatched ? 0.90 : 0.0,
      ShopTopic.lowStock: 0.0,
      ShopTopic.expiring: 0.0,
      ShopTopic.bestSellers: 0.0,
      ShopTopic.slowMovers: 0.0,
      ShopTopic.whatToOrder: 0.0,
      ShopTopic.report: 0.0,
      ShopTopic.expenses: 0.0,
      ShopTopic.billing: 0.0,
    };

    void matchKeywords(ShopTopic topic, List<String> keywords, double weight) {
      for (final kw in keywords) {
        if (lower.contains(kw)) {
          scores[topic] = min(1.0, (scores[topic] ?? 0.0) + weight);
        }
      }
    }

    matchKeywords(
      ShopTopic.sales,
      [
        'sale', 'sales', 'earning', 'earnings', 'revenue', 'income',
        'turnover', 'vasool', 'varumanam', 'collection', 'sold',
        'விற்பனை', 'வரவு', 'வருமானம்', 'விற்றது', 'வசூல்',
      ],
      0.45,
    );

    matchKeywords(
      ShopTopic.profitOrLoss,
      [
        'profit', 'loss', 'margin', 'labam', 'laabam', 'nashtam',
        'லாபம்', 'நஷ்டம்', 'ஆதாயம்',
      ],
      0.55,
    );

    matchKeywords(
      ShopTopic.lowStock,
      [
        'low stock', 'no stock', 'out of stock', 'shortage', 'depleted',
        'stock kammi', 'kuraindha stock', 'theerndhu', 'theernthu',
        'குறைந்த ஸ்டாக்', 'தீர்ந்து', 'இருப்பு குறைவு', 'இல்லை',
      ],
      0.55,
    );

    matchKeywords(
      ShopTopic.expiring,
      [
        'expire', 'expiring', 'expiry', 'expired', 'kaalaavadhi',
        'காலாவதி', 'கெட்டுப்போகும்',
      ],
      0.60,
    );

    matchKeywords(
      ShopTopic.bestSellers,
      [
        'best seller', 'best sellers', 'top product', 'top selling',
        'fast moving', 'most sold', 'அதிகம் விற்ற', 'டாப்',
      ],
      0.55,
    );

    matchKeywords(
      ShopTopic.slowMovers,
      [
        'slow mover', 'slow moving', 'dead stock', 'not selling',
        'stagnant', 'nalla pogala', 'மெதுவான', 'விற்காத',
      ],
      0.55,
    );

    matchKeywords(
      ShopTopic.whatToOrder,
      [
        'what to order', 'purchase order', 'supplier order', 'reorder',
        'draft', 'suggest order', 'என்ன ஆர்டர்', 'சரக்கு வாங்க',
      ],
      0.55,
    );

    matchKeywords(
      ShopTopic.report,
      [
        'report', 'daily report', 'summary', 'kanaku', 'business summary',
        'அறிக்கை', 'கணக்கு',
      ],
      0.50,
    );

    matchKeywords(
      ShopTopic.expenses,
      [
        'expense', 'expenses', 'selavu', 'spending', 'cost', 'spend',
        'செலவு', 'செலவுகள்',
      ],
      0.50,
    );

    matchKeywords(
      ShopTopic.billing,
      [
        'bill', 'billing', 'invoice', 'receipt', 'new bill', 'bill podu',
        'பில்', 'ரசீது',
      ],
      0.50,
    );

    return scores;
  }

  bool _hasProductQueryKeywords(String lower) {
    return lower.contains('stock') ||
        lower.contains('irukku') ||
        lower.contains('evlo') ||
        lower.contains('rate') ||
        lower.contains('price') ||
        lower.contains('விலை');
  }

  String _extractPeriod(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('yesterday') || lower.contains('நேற்று')) return 'yesterday';
    if (lower.contains('last week') || lower.contains('போன வாரம்')) return 'last_week';
    if (lower.contains('this week') || lower.contains('இந்த வாரம்')) return 'this_week';
    if (lower.contains('last month') || lower.contains('போன மாதம்')) return 'last_month';
    if (lower.contains('this month') || lower.contains('இந்த மாதம்') || lower.contains('month')) return 'this_month';
    if (lower.contains('7 days') || lower.contains('7 நாள்')) return 'last_7_days';
    if (lower.contains('30 days') || lower.contains('30 நாள்')) return 'last_30_days';
    return 'today';
  }

  Future<AssistantReply> _handleSalesTopic(String text, VoiceLanguage language) async {
    final period = _extractPeriod(text);
    final periodQuery = switch (period) {
      'yesterday' => 'yesterday sales',
      'this_week' => 'this week sales',
      'last_week' => 'last week sales',
      'this_month' => 'this month sales',
      'last_month' => 'last month sales',
      'last_7_days' => 'last 7 days sales',
      'last_30_days' => 'last 30 days sales',
      _ => 'today sales',
    };

    final reply = await ruleEngine.handle(periodQuery, language: language);
    final assumptionPrefix = language == VoiceLanguage.tamil
        ? '[விற்பனை பற்றிய தகவல்]\n'
        : '[Assuming you asked for sales]\n';

    return reply.copyWith(
      text: '$assumptionPrefix${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleProfitTopic(String text, VoiceLanguage language) async {
    final period = _extractPeriod(text);
    final periodQuery = switch (period) {
      'today' => 'today profit',
      'yesterday' => 'yesterday profit',
      'this_week' => 'this week profit',
      'last_week' => 'last week profit',
      'last_month' => 'last month profit',
      _ => 'this month profit',
    };

    final reply = await ruleEngine.handle(periodQuery, language: language);
    final assumptionPrefix = language == VoiceLanguage.tamil
        ? '[லாபம்/நஷ்டம் பற்றிய தகவல்]\n'
        : '[Assuming you asked for profit or loss]\n';

    return reply.copyWith(
      text: '$assumptionPrefix${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleLowStockTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('low stock', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[குறைந்த ஸ்டாக் விவரம்]\n${reply.text}'
          : '[Assuming you asked for low stock]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleExpiringTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('expiring products', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[காலாவதியாகும் பொருட்கள்]\n${reply.text}'
          : '[Assuming you asked for expiring items]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleBestSellersTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('best sellers', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[அதிகம் விற்கும் பொருட்கள்]\n${reply.text}'
          : '[Assuming you asked for top products]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleSlowMoversTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('slow movers', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[மெதுவாக விற்கும் பொருட்கள்]\n${reply.text}'
          : '[Assuming you asked for slow moving stock]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleWhatToOrderTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('suggest reorder', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[சரக்கு கொள்முதல் பரிந்துரை]\n${reply.text}'
          : '[Assuming you asked what to order]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleReportTopic(VoiceLanguage language) async {
    final reply = await ruleEngine.handle('daily report', language: language);
    return reply.copyWith(
      text: language == VoiceLanguage.tamil
          ? '[இன்றைய பிசினஸ் அறிக்கை]\n${reply.text}'
          : '[Assuming you asked for daily summary]\n${reply.text}',
      spokenText: TtsTextHelper.formatForSpeech(reply.text, language),
    );
  }

  Future<AssistantReply> _handleExpensesTopic(VoiceLanguage language) async {
    final now = DateTime.now();
    final thisMonthStart = DateTime(now.year, now.month, 1);
    final allExpenses = await expenseRepository.getAllExpenses();
    final monthExpenses = allExpenses.where((e) => !e.date.isBefore(thisMonthStart)).toList();
    final total = monthExpenses.fold<double>(0.0, (sum, e) => sum + e.amount);

    final text = language == VoiceLanguage.tamil
        ? '[செலவுகள் விவரம்]\nஇந்த மாத மொத்த செலவு ₹${total.round()} (${monthExpenses.length} செலவுகள் பதிவு செய்யப்பட்டுள்ளன).'
        : '[Assuming you asked about expenses]\nThis month\'s total expenses are ₹${total.round()} across ${monthExpenses.length} entries.';

    return AssistantReply(
      text: text,
      spokenText: TtsTextHelper.formatForSpeech(text, language),
      kind: ReplyKind.info,
      suggestedChips: language == VoiceLanguage.tamil
          ? ['இன்றைய விற்பனை', 'மாத லாபம்', 'குறைந்த ஸ்டாக்']
          : ["Today's sales", "This month profit", 'Low stock items'],
    );
  }

  Future<AssistantReply> _handleBillingTopic(VoiceLanguage language) async {
    final text = language == VoiceLanguage.tamil
        ? '[பில்லிங்]\nபுதிய பில் உருவாக்க Billing திரைக்கு செல்லவும் அல்லது "2 sugar bill podu" என்று சொல்லவும்.'
        : '[Billing guidance]\nTo create a new bill, go to the Billing tab or say e.g. "sell 2 sugar".';

    return AssistantReply(
      text: text,
      spokenText: TtsTextHelper.formatForSpeech(text, language),
      kind: ReplyKind.info,
      suggestedChips: language == VoiceLanguage.tamil
          ? ['இன்றைய விற்பனை', 'குறைந்த ஸ்டாக்', 'சரக்கு அறிக்கை']
          : ["Today's sales", 'Low stock items', 'Daily report'],
    );
  }

  Future<AssistantReply> _buildProductSummary(
    Product product,
    VoiceLanguage language,
    List<Product> allProducts,
  ) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final now = DateTime.now();
    final avg = analyticsService.averageDailySales(product.id, saleItems, sales, now);
    final daysLeft = avg > 0 ? (product.stock / avg).floor() : 99;

    final daysStr = daysLeft > 30 ? '>30' : '$daysLeft';

    final text = language == VoiceLanguage.tamil
        ? '${product.name} விவரம்:\n• இருப்பு: ${product.stock.toInt()} ${product.unit} (பாதுகாப்பு: ${product.safetyStock.toInt()} ${product.unit})\n• விலை: விற்பனை ₹${product.sellingPrice.round()} | அடக்கம் ₹${product.costPrice.round()}\n• சராசரி: ${avg.toStringAsFixed(1)} ${product.unit}/நாள் (~$daysStr நாட்கள் வரும்)'
        : '${product.name} summary:\n• Stock: ${product.stock.toInt()} ${product.unit} (Safety: ${product.safetyStock.toInt()} ${product.unit})\n• Price: Selling ₹${product.sellingPrice.round()} | Cost ₹${product.costPrice.round()}\n• Sales: ${avg.toStringAsFixed(1)} ${product.unit}/day (~$daysStr days left)';

    final chips = language == VoiceLanguage.tamil
        ? ['1 ${product.name} விற்பனை', '${product.name} ஸ்டாக் கூட்டு', 'இன்றைய விற்பனை']
        : ['Sell 1 ${product.name}', 'Add stock ${product.name}', "Today's sales"];

    return AssistantReply(
      text: text,
      spokenText: TtsTextHelper.formatForSpeech(text, language),
      kind: ReplyKind.info,
      suggestedChips: chips,
    );
  }

  AssistantReply _buildDidYouMeanReply(VoiceLanguage language) {
    final text = language == VoiceLanguage.tamil
        ? 'நீங்கள் என்ன கேட்கிறீர்கள் என்று தெளிவாகப் புரியவில்லை. இவற்றில் ஒன்றைக் கேட்கிறீர்களா?'
        : 'I\'m not sure which topic you meant. Did you mean one of these?';

    final chips = language == VoiceLanguage.tamil
        ? ['இன்றைய விற்பனை', 'குறைந்த ஸ்டாக்', 'மாத லாபம்']
        : ["Today's sales", 'Low stock items', 'This month profit'];

    return AssistantReply(
      text: text,
      spokenText: TtsTextHelper.formatForSpeech(text, language),
      kind: ReplyKind.info,
      suggestedChips: chips,
    );
  }
}
