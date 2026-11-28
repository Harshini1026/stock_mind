import '../../../core/utils/currency_formatter.dart';
import '../../../data/database/app_database.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/purchase_draft_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../services/analytics_service.dart';
import '../../services/purchase_draft_service.dart';
import '../../services/reorder_service.dart';
import '../../services/suggestions_service.dart';
import '../../voice/speech_services.dart';
import '../../voice/voice_models.dart';
import '../intent/intent_models.dart';
import '../intent/intent_parser.dart';
import '../nlp/product_matcher.dart';
import 'tts_text_helper.dart';

class PendingAction {
  final AssistantIntent intent;
  final Product product;
  final double quantity;
  final String unit;

  const PendingAction({
    required this.intent,
    required this.product,
    required this.quantity,
    required this.unit,
  });

  @override
  String toString() => '${intent.name}: ${quantity.toInt()} $unit ${product.name}';
}

class PendingDraftAction {
  final int draftId;
  final bool isApprove;

  const PendingDraftAction({
    required this.draftId,
    required this.isApprove,
  });
}

class PendingClarification {
  final AssistantIntent intent;
  final double? quantity;
  final String? unit;
  final List<ProductMatchCandidate> candidates;

  const PendingClarification({
    required this.intent,
    this.quantity,
    this.unit,
    this.candidates = const [],
  });
}

class RuleBasedAssistantEngine implements AssistantEngine {
  final ProductRepository productRepository;
  final SalesRepository salesRepository;
  final ExpenseRepository expenseRepository;
  final AnalyticsService analyticsService;
  final ReorderService reorderService;
  final SuggestionsService suggestionsService;
  final PurchaseDraftRepository purchaseDraftRepository;
  final PurchaseDraftService purchaseDraftService;

  PendingAction? pendingAction;
  PendingDraftAction? pendingDraftAction;
  PendingClarification? pendingClarification;
  Product? lastMentionedProduct;

  RuleBasedAssistantEngine({
    required this.productRepository,
    required this.salesRepository,
    required this.expenseRepository,
    required this.analyticsService,
    required this.reorderService,
    required this.suggestionsService,
    PurchaseDraftRepository? purchaseDraftRepository,
    PurchaseDraftService? purchaseDraftService,
  })  : purchaseDraftRepository = purchaseDraftRepository ??
            PurchaseDraftRepository(salesRepository.db),
        purchaseDraftService = purchaseDraftService ??
            PurchaseDraftService(
              draftRepository: purchaseDraftRepository ??
                  PurchaseDraftRepository(salesRepository.db),
              productRepository: productRepository,
              salesRepository: salesRepository,
              reorderService: reorderService,
            );

  @override
  Future<AssistantReply> handle(String text, {required VoiceLanguage language}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return _buildReply(
        text: 'Enna pannanum nu sollunga.',
        kind: ReplyKind.info,
      );
    }

    // 1. Fetch current product catalog to construct parser
    final products = await productRepository.getAllProducts();
    final parser = IntentParser(products);
    final parseResult = parser.parse(cleanText);

    // 2. Handle Pending Confirmation Flow first if active
    if (pendingAction != null) {
      if (parseResult.intent == AssistantIntent.confirmYes) {
        return _executePendingAction();
      } else if (parseResult.intent == AssistantIntent.confirmNo ||
          parseResult.intent == AssistantIntent.cancel) {
        return _cancelPendingAction();
      }
      // If user typed a completely different action or query, clear pending action and proceed
      pendingAction = null;
    }

    // 2b. Handle Pending Draft Confirmation Flow if active
    if (pendingDraftAction != null) {
      final action = pendingDraftAction!;
      final lower = cleanText.toLowerCase();
      final isNo = parseResult.intent == AssistantIntent.confirmNo ||
          parseResult.intent == AssistantIntent.cancel ||
          lower == 'vendaam' ||
          lower == 'vendam' ||
          lower == 'venaam' ||
          lower == 'no' ||
          lower == 'illa';
      final isYes = !isNo &&
          (parseResult.intent == AssistantIntent.confirmYes ||
              lower == 'approve' ||
              lower == 'aama' ||
              lower == 'yes' ||
              lower == 'sari');

      if (isYes) {
        pendingDraftAction = null;
        if (action.isApprove) {
          await purchaseDraftService.approve(action.draftId);
          return _buildReply(
            text: 'Draft #${action.draftId} approved! Orders tab-la paakkalam.',
            kind: ReplyKind.success,
            suggestedChips: const ['Orders tab', 'Today sales', 'Low stock'],
          );
        } else {
          await purchaseDraftService.discard(action.draftId);
          return _buildReply(
            text: 'Draft #${action.draftId} discard panniyachu.',
            kind: ReplyKind.success,
          );
        }
      } else if (isNo) {
        pendingDraftAction = null;
        if (action.isApprove) {
          return _buildReply(
            text: 'Sari, draft save pannitten. Orders tab-la paakkalam.',
            kind: ReplyKind.info,
          );
        } else {
          return _buildReply(
            text: 'Sari, draft apdiye irukku.',
            kind: ReplyKind.info,
          );
        }
      }
      pendingDraftAction = null;
    }

    // 3. Handle Pending Clarification Flow if active
    if (pendingClarification != null) {
      if (parseResult.intent == AssistantIntent.cancel) {
        pendingClarification = null;
        return _buildReply(text: 'Cancelled. Enna pannanum?', kind: ReplyKind.info);
      }

      // Check if user specified a candidate product
      final candidateMatch = parser.parse(cleanText);
      if (candidateMatch.entities.product != null) {
        final clarifiedProduct = candidateMatch.entities.product!;
        final intent = pendingClarification!.intent;
        final qty = pendingClarification!.quantity ?? candidateMatch.entities.quantity ?? 1.0;
        final unit = pendingClarification!.unit ?? candidateMatch.entities.unit ?? clarifiedProduct.unit;

        pendingClarification = null;
        return _prepareActionConfirmation(
          intent: intent,
          product: clarifiedProduct,
          quantity: qty,
          unit: unit,
          parseResult: parseResult,
        );
      }
    }

    // Update last mentioned product if found in current query
    if (parseResult.entities.product != null) {
      lastMentionedProduct = parseResult.entities.product;
    }

    // 4. Check for Product Ambiguity (skip for createBill which handles multi-items directly)
    if (parseResult.intent != AssistantIntent.createBill &&
        parseResult.entities.productAmbiguity &&
        parseResult.matchedCandidates.length >= 2) {
      final c1 = parseResult.matchedCandidates[0].product;
      final c2 = parseResult.matchedCandidates[1].product;

      pendingClarification = PendingClarification(
        intent: parseResult.intent,
        quantity: parseResult.entities.quantity,
        unit: parseResult.entities.unit,
        candidates: parseResult.matchedCandidates,
      );

      final question = 'Edhu product? ${c1.name}-a, illa ${c2.name}-a?';
      return _buildReply(
        text: question,
        kind: ReplyKind.clarification,
        actionButtons: [
          AssistantActionButton(label: c1.name, actionText: c1.name, isPrimary: true),
          AssistantActionButton(label: c2.name, actionText: c2.name),
          const AssistantActionButton(label: 'Cancel [Venaam]', actionText: 'cancel', isDestructive: true),
        ],
        parseResult: parseResult,
      );
    }

    // 5. Route by Intent
    switch (parseResult.intent) {
      case AssistantIntent.recordSale:
        return _handleRecordSale(parseResult, products);

      case AssistantIntent.addStock:
        return _handleAddStock(parseResult, products);

      case AssistantIntent.updateStock:
        return _handleUpdateStock(parseResult, products);

      case AssistantIntent.createPurchaseDraft:
        return _handleCreatePurchaseDraft(products, parseResult);

      case AssistantIntent.approveDraft:
        return _handleApproveDraft(parseResult);

      case AssistantIntent.discardDraft:
        return _handleDiscardDraft(parseResult);

      case AssistantIntent.createBill:
        return _handleCreateBill(parseResult);

      case AssistantIntent.todaySales:
        return _handleTodaySales(parseResult);

      case AssistantIntent.monthlyProfit:
        return _handleMonthlyProfit(products, parseResult);

      case AssistantIntent.bestSeller:
        return _handleBestSeller(products, parseResult);

      case AssistantIntent.slowMovers:
        return _handleSlowMovers(products, parseResult);

      case AssistantIntent.lowStock:
        return _handleLowStock(products, parseResult);

      case AssistantIntent.expiringProducts:
        return _handleExpiring(products, parseResult);

      case AssistantIntent.whatToOrder:
        return _handleWhatToOrder(products, parseResult);

      case AssistantIntent.salesTips:
        return _handleSalesTips(products, parseResult);

      case AssistantIntent.dailyReport:
        return _handleDailyReport(products, parseResult);

      case AssistantIntent.productStock:
        return _handleProductStock(parseResult, products);

      case AssistantIntent.confirmYes:
        return _buildReply(text: 'Confirm panna pending actions edhuvum illa.', kind: ReplyKind.info, parseResult: parseResult);

      case AssistantIntent.confirmNo:
      case AssistantIntent.cancel:
        return _buildReply(text: 'Sari. Enna pannanum nu sollunga.', kind: ReplyKind.info, parseResult: parseResult);

      case AssistantIntent.help:
        return _handleHelp(parseResult);

      case AssistantIntent.unknown:
        return _handleUnknown(parseResult);
    }
  }

  // --- ACTIONS WITH CONFIRMATION ---

  Future<AssistantReply> _handleRecordSale(ParseResult parseResult, List<Product> products) async {
    final product = parseResult.entities.product ?? lastMentionedProduct;
    if (product == null) {
      pendingClarification = PendingClarification(
        intent: AssistantIntent.recordSale,
        quantity: parseResult.entities.quantity,
        unit: parseResult.entities.unit,
      );
      return _buildReply(
        text: 'Endha product sell pannanu sollunga? (e.g. Sugar, Rice)',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final qty = parseResult.entities.quantity;
    if (qty == null) {
      pendingClarification = PendingClarification(
        intent: AssistantIntent.recordSale,
        quantity: null,
        unit: parseResult.entities.unit,
      );
      return _buildReply(
        text: '${product.name} evlo quantity sell aachu nu sollunga? (e.g. 5 ${product.unit})',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final freshProduct = await productRepository.getProductById(product.id) ?? product;

    // Stock sufficiency check
    if (freshProduct.stock < qty) {
      return _buildReply(
        text: '${freshProduct.name} stock ${freshProduct.stock.toInt()} ${freshProduct.unit} dhaan irukku. ${qty.toInt()} ${freshProduct.unit} sell panna mudiyadhu.',
        kind: ReplyKind.error,
        parseResult: parseResult,
      );
    }

    return _prepareActionConfirmation(
      intent: AssistantIntent.recordSale,
      product: freshProduct,
      quantity: qty,
      unit: parseResult.entities.unit ?? freshProduct.unit,
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleAddStock(ParseResult parseResult, List<Product> products) async {
    final product = parseResult.entities.product ?? lastMentionedProduct;
    if (product == null) {
      pendingClarification = PendingClarification(
        intent: AssistantIntent.addStock,
        quantity: parseResult.entities.quantity,
        unit: parseResult.entities.unit,
      );
      return _buildReply(
        text: 'Endha product-ku stock add pannanum? (e.g. Rice, Oil)',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final qty = parseResult.entities.quantity;
    if (qty == null) {
      pendingClarification = PendingClarification(
        intent: AssistantIntent.addStock,
        quantity: null,
        unit: parseResult.entities.unit,
      );
      return _buildReply(
        text: '${product.name} evlo quantity vandhuchu? (e.g. 50 ${product.unit})',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final freshProduct = await productRepository.getProductById(product.id) ?? product;

    return _prepareActionConfirmation(
      intent: AssistantIntent.addStock,
      product: freshProduct,
      quantity: qty,
      unit: parseResult.entities.unit ?? freshProduct.unit,
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleUpdateStock(ParseResult parseResult, List<Product> products) async {
    final product = parseResult.entities.product ?? lastMentionedProduct;
    if (product == null) {
      return _buildReply(
        text: 'Endha product stock maathanum nu sollunga.',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final qty = parseResult.entities.quantity;
    if (qty == null) {
      return _buildReply(
        text: '${product.name} new stock value evlo?',
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final freshProduct = await productRepository.getProductById(product.id) ?? product;

    return _prepareActionConfirmation(
      intent: AssistantIntent.updateStock,
      product: freshProduct,
      quantity: qty,
      unit: parseResult.entities.unit ?? freshProduct.unit,
      parseResult: parseResult,
    );
  }

  AssistantReply _prepareActionConfirmation({
    required AssistantIntent intent,
    required Product product,
    required double quantity,
    required String unit,
    ParseResult? parseResult,
  }) {
    pendingAction = PendingAction(
      intent: intent,
      product: product,
      quantity: quantity,
      unit: unit,
    );

    String confirmPrompt;
    switch (intent) {
      case AssistantIntent.recordSale:
        confirmPrompt = '${quantity.toInt()} $unit ${product.name} sale record pannava?';
        break;
      case AssistantIntent.addStock:
        confirmPrompt = '${quantity.toInt()} $unit ${product.name} stock add pannava?';
        break;
      case AssistantIntent.updateStock:
        confirmPrompt = '${product.name} stock ${quantity.toInt()} $unit nu set pannava?';
        break;
      default:
        confirmPrompt = 'Confirm pannava?';
    }

    return _buildReply(
      text: confirmPrompt,
      kind: ReplyKind.confirmation,
      actionButtons: const [
        AssistantActionButton(label: 'Aama [Yes]', actionText: 'aama', isPrimary: true),
        AssistantActionButton(label: 'Venaam [No]', actionText: 'venaam', isDestructive: true),
      ],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _executePendingAction() async {
    final action = pendingAction!;
    pendingAction = null;

    try {
      if (action.intent == AssistantIntent.recordSale) {
        await salesRepository.recordSaleAtomic(
          productId: action.product.id,
          quantity: action.quantity,
          unitPrice: action.product.sellingPrice,
          unitCost: action.product.costPrice,
        );

        final updated = await productRepository.getProductById(action.product.id);
        final bal = updated?.stock.toInt() ?? (action.product.stock - action.quantity).toInt();
        return _buildReply(
          text: 'Done! ${action.product.name} ${action.quantity.toInt()} ${action.unit} sale record aayiduchu. Balance stock: $bal ${action.unit}.',
          kind: ReplyKind.success,
        );
      } else if (action.intent == AssistantIntent.addStock) {
        final newStock = action.product.stock + action.quantity;
        await productRepository.adjustStock(
          productId: action.product.id,
          newStock: newStock,
          quantityChange: action.quantity,
          movementType: 'manual',
          note: 'Voice stock addition',
        );

        return _buildReply(
          text: 'Done! ${action.product.name}-ku ${action.quantity.toInt()} ${action.unit} stock serthachu. Total stock: ${newStock.toInt()} ${action.unit}.',
          kind: ReplyKind.success,
        );
      } else if (action.intent == AssistantIntent.updateStock) {
        final diff = action.quantity - action.product.stock;
        await productRepository.adjustStock(
          productId: action.product.id,
          newStock: action.quantity,
          quantityChange: diff,
          movementType: 'manual',
          note: 'Voice stock count adjustment',
        );

        return _buildReply(
          text: 'Done! ${action.product.name} stock ${action.quantity.toInt()} ${action.unit} nu update panniyachu.',
          kind: ReplyKind.success,
        );
      }
    } catch (e) {
      return _buildReply(
        text: 'Action panna mudiyala: $e',
        kind: ReplyKind.error,
      );
    }

    return _buildReply(text: 'Done!', kind: ReplyKind.success);
  }

  AssistantReply _cancelPendingAction() {
    pendingAction = null;
    return _buildReply(
      text: 'Action cancel panniten. Vera enna pannanum?',
      kind: ReplyKind.info,
    );
  }

  // --- QUERIES & REPORTS ---

  Future<AssistantReply> _handleCreatePurchaseDraft(List<Product> products, ParseResult parseResult) async {
    final draftId = await purchaseDraftService.createFromSuggestions();
    if (draftId == null) {
      return _buildReply(
        text: 'Ella products-um safety stock-ku mela irukku. Reorder theva illa.',
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final detail = await purchaseDraftService.getDraftDetail(draftId);
    if (detail == null || detail.items.isEmpty) {
      return _buildReply(
        text: 'Ella products-um safety stock-ku mela irukku. Reorder theva illa.',
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final topNames = detail.items.take(3).map((it) => it.product.name).join(', ');
    final totalCost = detail.totalEstimatedCost.toInt();

    pendingDraftAction = PendingDraftAction(draftId: draftId, isApprove: true);

    return _buildReply(
      text: '$topNames-ku draft ready. Total $totalCost rupees. Approve pannava?',
      kind: ReplyKind.confirmation,
      actionButtons: [
        const AssistantActionButton(
          label: 'Approve [Aama]',
          actionText: 'yes',
          isPrimary: true,
        ),
        const AssistantActionButton(
          label: 'Leave as Draft [Vendaam]',
          actionText: 'no',
        ),
      ],
      suggestedChips: const ['Yes', 'No'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleApproveDraft(ParseResult parseResult) async {
    int? targetId = parseResult.entities.draftId;
    if (targetId == null) {
      final drafts = await purchaseDraftRepository.getAllDrafts();
      final pending = drafts.where((d) => d.status.toLowerCase() == 'draft').toList();
      if (pending.isEmpty) {
        return _buildReply(
          text: 'Approve panna pending draft edhuvum illa. "Create draft" nu solli pudhu draft create pannalam.',
          kind: ReplyKind.info,
          parseResult: parseResult,
        );
      }
      targetId = pending.first.id;
    }

    pendingDraftAction = PendingDraftAction(draftId: targetId, isApprove: true);

    return _buildReply(
      text: 'Draft #$targetId approve pannava?',
      kind: ReplyKind.confirmation,
      actionButtons: [
        const AssistantActionButton(
          label: 'Approve [Aama]',
          actionText: 'yes',
          isPrimary: true,
        ),
        const AssistantActionButton(
          label: 'Vendaam',
          actionText: 'no',
        ),
      ],
      suggestedChips: const ['Yes', 'No'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleDiscardDraft(ParseResult parseResult) async {
    int? targetId = parseResult.entities.draftId;
    if (targetId == null) {
      final drafts = await purchaseDraftRepository.getAllDrafts();
      final pending = drafts.where((d) => d.status.toLowerCase() == 'draft').toList();
      if (pending.isEmpty) {
        return _buildReply(
          text: 'Discard panna draft edhuvum illa.',
          kind: ReplyKind.info,
          parseResult: parseResult,
        );
      }
      targetId = pending.first.id;
    }

    pendingDraftAction = PendingDraftAction(draftId: targetId, isApprove: false);

    return _buildReply(
      text: 'Draft #$targetId discard pannava?',
      kind: ReplyKind.confirmation,
      actionButtons: [
        const AssistantActionButton(
          label: 'Discard [Aama]',
          actionText: 'yes',
          isDestructive: true,
        ),
        const AssistantActionButton(
          label: 'Vendaam',
          actionText: 'no',
        ),
      ],
      suggestedChips: const ['Yes', 'No'],
      parseResult: parseResult,
    );
  }

  AssistantReply _handleCreateBill(ParseResult parseResult) {
    return _buildReply(
      text: 'Billing screen open panren.',
      kind: ReplyKind.success,
      navigationEvent: NavigationEvent(
        target: 'billing',
        args: parseResult.entities.billItems,
      ),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleTodaySales(ParseResult parseResult) async {
    final now = DateTime.now();
    final sales = await salesRepository.getAllSales();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    double todayTotal = 0.0;
    double yesterdayTotal = 0.0;

    for (final s in sales) {
      final sDate = DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day);
      if (sDate == today) {
        todayTotal += s.totalAmount;
      } else if (sDate == yesterday) {
        yesterdayTotal += s.totalAmount;
      }
    }

    String reply;
    if (yesterdayTotal > 0) {
      final diff = todayTotal - yesterdayTotal;
      final pct = ((diff.abs() / yesterdayTotal) * 100).round();
      if (diff >= 0) {
        reply = 'Innaiku sales ₹${CurrencyFormatter.format(todayTotal)}. Nethu vida $pct% adhigam.';
      } else {
        reply = 'Innaiku sales ₹${CurrencyFormatter.format(todayTotal)}. Nethu vida $pct% kammi.';
      }
    } else {
      reply = 'Innaiku sales ₹${CurrencyFormatter.format(todayTotal)}.';
    }

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Indha month profit', 'Low stock items', 'What to order'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleMonthlyProfit(List<Product> products, ParseResult parseResult) async {
    final now = DateTime.now();
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final expenses = await expenseRepository.getAllExpenses();

    final report = analyticsService.monthlyReport(
      products,
      saleItems,
      sales,
      expenses,
      year: now.year,
      month: now.month,
    );
    final reply = 'Indha maasam estimated profit ₹${CurrencyFormatter.format(report.estimatedProfit)}. (Sales ₹${CurrencyFormatter.format(report.revenue)}, Expenses ₹${CurrencyFormatter.format(report.expensesTotal)}).';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Today sales', 'Best sellers', 'Low stock'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleBestSeller(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;

    final best = analyticsService.bestSellers(products, saleItems, sales, limit: 3);
    if (best.isEmpty) {
      return _buildReply(text: 'Sales history edhuvum illa.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final top = best.first;
    final reply = 'Top seller: ${top.product.name} (${top.unitsSold.toInt()} units, ₹${CurrencyFormatter.format(top.revenue)}).';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Slow moving items', 'Today sales', 'What to order'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleSlowMovers(List<Product> products, ParseResult parseResult) async {
    final now = DateTime.now();
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;

    final slow = analyticsService.slowMovers(products, saleItems, sales, now);
    if (slow.isEmpty) {
      return _buildReply(text: 'Slow moving items edhuvum illa. Ella products-um nalla sell aagudhu.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final topSlow = slow.take(2).map((s) => '${s.product.name} (stock ${s.product.stock.toInt()}, weekly sales ${s.weeklySales.toInt()})').join(', ');
    final reply = 'Slow moving items: $topSlow.';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Discount suggestions', 'What to order', 'Today sales'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleLowStock(List<Product> products, ParseResult parseResult) async {
    final low = products.where((p) => p.stock <= p.safetyStock).toList();
    if (low.isEmpty) {
      return _buildReply(text: 'Low stock items edhuvum illa. Stock safe-a irukku.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final itemsStr = low.take(3).map((p) => '${p.name} (${p.stock.toInt()} ${p.unit})').join(', ');
    final reply = '${low.length} products low stock-la irukku: $itemsStr.';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['What to order', 'Purchase draft ready pannu', 'Today sales'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleExpiring(List<Product> products, ParseResult parseResult) async {
    final expiring = await productRepository.getExpiringProducts(10);
    if (expiring.isEmpty) {
      return _buildReply(text: 'Adutha 10 days-la expire aaga pora items edhuvum illa.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final now = DateTime.now();
    final top = expiring.first;
    final days = top.expiryDate != null ? top.expiryDate!.difference(now).inDays : 0;
    final reply = '${expiring.length} items seekiram expire aagudhu: ${top.name} ($days days-la expiry).';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Low stock items', 'Discount suggestions', 'Today sales'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleWhatToOrder(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final now = DateTime.now();

    final batch = reorderService.suggestOrders(products, saleItems, sales, now);
    if (batch.items.isEmpty) {
      return _buildReply(text: 'Reorder theva illa. Ella items stock-um safe-a irukku.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final topOrders = batch.items.take(3).map((e) => '${e.product.name} (order ${e.suggestedQuantity} ${e.product.unit})').join(', ');
    final reply = 'Order panna vendiya items: $topOrders.';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      actionButtons: const [
        AssistantActionButton(label: 'Draft Order Podu', actionText: 'purchase draft ready pannu', isPrimary: true),
      ],
      suggestedChips: const ['Purchase draft ready pannu', 'Low stock items'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleSalesTips(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final now = DateTime.now();

    final suggestions = suggestionsService.generateSuggestions(
      products,
      saleItems,
      sales,
      now,
    );

    if (suggestions.isEmpty) {
      return _buildReply(text: 'Sales increase panna: Fast moving products stock eppovum maintain pannunga.', kind: ReplyKind.info, parseResult: parseResult);
    }

    final top = suggestions.first;
    final reply = 'Sales tip: ${top.title}. ${top.explanation}';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['What to order', 'Best sellers', 'Today sales'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleDailyReport(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final expenses = await expenseRepository.getAllExpenses();
    final now = DateTime.now();

    final report = analyticsService.dailyReport(products, saleItems, sales, expenses, now);
    final reply = 'Today summary: Sales ₹${CurrencyFormatter.format(report.revenue)}, Estimated profit ₹${CurrencyFormatter.format(report.estimatedProfit)}, ${report.lowStockAlerts.length} low stock alerts.';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: const ['Monthly profit', 'What to order', 'Low stock'],
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleProductStock(ParseResult parseResult, List<Product> products) async {
    final product = parseResult.entities.product ?? lastMentionedProduct;
    if (product == null) {
      return _buildReply(text: 'Endha product stock paakanum nu sollunga.', kind: ReplyKind.clarification, parseResult: parseResult);
    }

    final fresh = await productRepository.getProductById(product.id) ?? product;
    final reply = '${fresh.name}: stock ${fresh.stock.toInt()} ${fresh.unit} irukku. (Safety stock: ${fresh.safetyStock.toInt()}).';

    return _buildReply(
      text: reply,
      kind: ReplyKind.info,
      suggestedChips: [
        '${fresh.name} sell pannu',
        'Add stock ${fresh.name}',
        'Today sales',
      ],
      parseResult: parseResult,
    );
  }

  AssistantReply _handleHelp(ParseResult parseResult) {
    const text = 'StockMind voice commands:\n'
        '• "10 sugar vitten" (record sale)\n'
        '• "Add 50 kg rice" (stock addition)\n'
        '• "Today sales" (daily collection)\n'
        '• "Low stock items" (shortage alert)\n'
        '• "What to order" (supplier reorder)\n'
        '• "Purchase draft ready pannu"';

    return _buildReply(
      text: text,
      kind: ReplyKind.info,
      suggestedChips: const ['Today sales', 'Low stock items', 'What to order', 'Purchase draft ready pannu'],
      parseResult: parseResult,
    );
  }

  AssistantReply _handleUnknown(ParseResult parseResult) {
    return _buildReply(
      text: 'Puriyala. Neenga "today sales", "low stock", or "10 sugar packets vitten" nu solla mudiyum.',
      kind: ReplyKind.info,
      suggestedChips: const ['Today sales', 'Low stock items', 'What to order'],
      parseResult: parseResult,
    );
  }

  AssistantReply _buildReply({
    required String text,
    required ReplyKind kind,
    List<AssistantActionButton> actionButtons = const [],
    List<String> suggestedChips = const [],
    ParseResult? parseResult,
    NavigationEvent? navigationEvent,
  }) {
    return AssistantReply(
      text: text,
      spokenText: TtsTextHelper.formatForSpeech(text),
      kind: kind,
      actionButtons: actionButtons,
      suggestedChips: suggestedChips,
      parseTrace: parseResult,
      navigationEvent: navigationEvent,
    );
  }
}
