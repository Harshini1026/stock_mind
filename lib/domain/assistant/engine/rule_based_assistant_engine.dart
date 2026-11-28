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
import '../l10n/assistant_strings.dart';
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

  AppLanguage _currentLanguage = AppLanguage.tanglish;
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
    _currentLanguage = language;
    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return _buildReply(
        template: AssistantStrings.emptyInput(),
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
          lower == 'illa' ||
          lower == 'இல்லை';
      final isYes = !isNo &&
          (parseResult.intent == AssistantIntent.confirmYes ||
              lower == 'approve' ||
              lower == 'aama' ||
              lower == 'yes' ||
              lower == 'sari' ||
              lower == 'ஆம்');

      if (isYes) {
        pendingDraftAction = null;
        if (action.isApprove) {
          await purchaseDraftService.approve(action.draftId);
          return _buildReply(
            template: AssistantStrings.draftApproved(action.draftId),
            kind: ReplyKind.success,
            suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
          );
        } else {
          await purchaseDraftService.discard(action.draftId);
          return _buildReply(
            template: AssistantStrings.draftDiscarded(action.draftId),
            kind: ReplyKind.success,
          );
        }
      } else if (isNo) {
        pendingDraftAction = null;
        if (action.isApprove) {
          return _buildReply(
            template: AssistantStrings.draftSaved(),
            kind: ReplyKind.info,
          );
        } else {
          return _buildReply(
            template: AssistantStrings.draftKept(),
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
        return _buildReply(
          template: AssistantStrings.cancelledShort(),
          kind: ReplyKind.info,
        );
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

      final cancelLabel = AssistantStrings.buttonCancel().forLanguage(_currentLanguage);
      return _buildReply(
        template: AssistantStrings.whichProductAmbiguity(c1.name, c2.name),
        kind: ReplyKind.clarification,
        actionButtons: [
          AssistantActionButton(label: c1.name, actionText: c1.name, isPrimary: true),
          AssistantActionButton(label: c2.name, actionText: c2.name),
          AssistantActionButton(label: cancelLabel, actionText: 'cancel', isDestructive: true),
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
        return _buildReply(
          template: AssistantStrings.noPendingActions(),
          kind: ReplyKind.info,
          parseResult: parseResult,
        );

      case AssistantIntent.confirmNo:
      case AssistantIntent.cancel:
        return _buildReply(
          template: AssistantStrings.actionCancelled(),
          kind: ReplyKind.info,
          parseResult: parseResult,
        );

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
        template: AssistantStrings.whatProductToSell(),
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
        template: AssistantStrings.whatQuantityToSell(product.name, product.unit),
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final freshProduct = await productRepository.getProductById(product.id) ?? product;

    // Stock sufficiency check
    if (freshProduct.stock < qty) {
      return _buildReply(
        template: AssistantStrings.insufficientStock(
          freshProduct.name,
          freshProduct.stock.toInt(),
          qty.toInt(),
          freshProduct.unit,
        ),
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
        template: AssistantStrings.whatProductToAddStock(),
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
        template: AssistantStrings.whatQuantityToAddStock(product.name, product.unit),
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
        template: AssistantStrings.whatProductToUpdateStock(),
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final qty = parseResult.entities.quantity;
    if (qty == null) {
      return _buildReply(
        template: AssistantStrings.whatNewStockValue(product.name),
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

    LocalizedText confirmPrompt;
    switch (intent) {
      case AssistantIntent.recordSale:
        confirmPrompt = AssistantStrings.recordSaleConfirm(product.name, quantity.toInt(), unit);
        break;
      case AssistantIntent.addStock:
        confirmPrompt = AssistantStrings.addStockConfirm(product.name, quantity.toInt(), unit);
        break;
      case AssistantIntent.updateStock:
        confirmPrompt = AssistantStrings.updateStockConfirm(product.name, quantity.toInt(), unit);
        break;
      default:
        confirmPrompt = AssistantStrings.genericConfirm();
    }

    final yesLabel = AssistantStrings.buttonYes().forLanguage(_currentLanguage);
    final noLabel = AssistantStrings.buttonNo().forLanguage(_currentLanguage);

    return _buildReply(
      template: confirmPrompt,
      kind: ReplyKind.confirmation,
      actionButtons: [
        AssistantActionButton(label: yesLabel, actionText: 'aama', isPrimary: true),
        AssistantActionButton(label: noLabel, actionText: 'venaam', isDestructive: true),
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
          template: AssistantStrings.saleRecorded(
            action.product.name,
            action.quantity.toInt(),
            action.unit,
            bal,
          ),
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
          template: AssistantStrings.stockAdded(
            action.product.name,
            action.quantity.toInt(),
            action.unit,
            newStock.toInt(),
          ),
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
          template: AssistantStrings.stockUpdated(
            action.product.name,
            action.quantity.toInt(),
            action.unit,
          ),
          kind: ReplyKind.success,
        );
      }
    } catch (e) {
      return _buildReply(
        template: AssistantStrings.actionFailed(e.toString()),
        kind: ReplyKind.error,
      );
    }

    return _buildReply(
      template: AssistantStrings.readyDone(),
      kind: ReplyKind.success,
    );
  }

  AssistantReply _cancelPendingAction() {
    pendingAction = null;
    return _buildReply(
      template: AssistantStrings.actionCancelled(),
      kind: ReplyKind.info,
    );
  }

  // --- QUERIES & REPORTS ---

  Future<AssistantReply> _handleCreatePurchaseDraft(List<Product> products, ParseResult parseResult) async {
    final draftId = await purchaseDraftService.createFromSuggestions();
    if (draftId == null) {
      return _buildReply(
        template: AssistantStrings.noReorderNeeded(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final detail = await purchaseDraftService.getDraftDetail(draftId);
    if (detail == null || detail.items.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noReorderNeeded(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final topNames = detail.items.take(3).map((it) => it.product.name).join(', ');
    final totalCost = detail.totalEstimatedCost.toInt();

    pendingDraftAction = PendingDraftAction(draftId: draftId, isApprove: true);

    final approveLabel = AssistantStrings.buttonApprove().forLanguage(_currentLanguage);
    final leaveLabel = AssistantStrings.buttonLeaveDraft().forLanguage(_currentLanguage);

    return _buildReply(
      template: AssistantStrings.createDraftConfirm(topNames, totalCost),
      kind: ReplyKind.confirmation,
      actionButtons: [
        AssistantActionButton(
          label: approveLabel,
          actionText: 'yes',
          isPrimary: true,
        ),
        AssistantActionButton(
          label: leaveLabel,
          actionText: 'no',
        ),
      ],
      suggestedChips: [
        AssistantStrings.buttonYes().forLanguage(_currentLanguage),
        AssistantStrings.buttonNo().forLanguage(_currentLanguage),
      ],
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
          template: AssistantStrings.noPendingDraftToApprove(),
          kind: ReplyKind.info,
          parseResult: parseResult,
        );
      }
      targetId = pending.first.id;
    }

    pendingDraftAction = PendingDraftAction(draftId: targetId, isApprove: true);

    final approveLabel = AssistantStrings.buttonApprove().forLanguage(_currentLanguage);
    final noLabel = AssistantStrings.buttonNo().forLanguage(_currentLanguage);

    return _buildReply(
      template: AssistantStrings.approveDraftConfirm(targetId),
      kind: ReplyKind.confirmation,
      actionButtons: [
        AssistantActionButton(
          label: approveLabel,
          actionText: 'yes',
          isPrimary: true,
        ),
        AssistantActionButton(
          label: noLabel,
          actionText: 'no',
        ),
      ],
      suggestedChips: [
        AssistantStrings.buttonYes().forLanguage(_currentLanguage),
        AssistantStrings.buttonNo().forLanguage(_currentLanguage),
      ],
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
          template: AssistantStrings.noDraftToDiscard(),
          kind: ReplyKind.info,
          parseResult: parseResult,
        );
      }
      targetId = pending.first.id;
    }

    pendingDraftAction = PendingDraftAction(draftId: targetId, isApprove: false);

    final discardLabel = AssistantStrings.buttonDiscard().forLanguage(_currentLanguage);
    final noLabel = AssistantStrings.buttonNo().forLanguage(_currentLanguage);

    return _buildReply(
      template: AssistantStrings.discardDraftConfirm(targetId),
      kind: ReplyKind.confirmation,
      actionButtons: [
        AssistantActionButton(
          label: discardLabel,
          actionText: 'yes',
          isDestructive: true,
        ),
        AssistantActionButton(
          label: noLabel,
          actionText: 'no',
        ),
      ],
      suggestedChips: [
        AssistantStrings.buttonYes().forLanguage(_currentLanguage),
        AssistantStrings.buttonNo().forLanguage(_currentLanguage),
      ],
      parseResult: parseResult,
    );
  }

  AssistantReply _handleCreateBill(ParseResult parseResult) {
    return _buildReply(
      template: AssistantStrings.createBillOpening(),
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

    LocalizedText replyTemplate;
    if (yesterdayTotal > 0) {
      final diff = todayTotal - yesterdayTotal;
      final pct = ((diff.abs() / yesterdayTotal) * 100).round();
      if (diff >= 0) {
        replyTemplate = AssistantStrings.todaySalesDiffHigher(todayTotal.toInt(), pct);
      } else {
        replyTemplate = AssistantStrings.todaySalesDiffLower(todayTotal.toInt(), pct);
      }
    } else {
      replyTemplate = AssistantStrings.todaySalesNoYesterday(todayTotal.toInt());
    }

    return _buildReply(
      template: replyTemplate,
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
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

    return _buildReply(
      template: AssistantStrings.monthlyProfit(
        report.estimatedProfit.toInt(),
        report.revenue.toInt(),
        report.expensesTotal.toInt(),
      ),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleBestSeller(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;

    final best = analyticsService.bestSellers(products, saleItems, sales, limit: 3);
    if (best.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noBestSellers(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final top = best.first;
    return _buildReply(
      template: AssistantStrings.bestSeller(top.product.name, top.unitsSold.toInt(), top.revenue.toInt()),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleSlowMovers(List<Product> products, ParseResult parseResult) async {
    final now = DateTime.now();
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;

    final slow = analyticsService.slowMovers(products, saleItems, sales, now);
    if (slow.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noSlowMovers(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final topSlow = slow.take(2).map((s) => '${s.product.name} (stock ${s.product.stock.toInt()}, weekly sales ${s.weeklySales.toInt()})').join(', ');

    return _buildReply(
      template: AssistantStrings.slowMovers(topSlow),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleLowStock(List<Product> products, ParseResult parseResult) async {
    final low = products.where((p) => p.stock <= p.safetyStock).toList();
    if (low.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noLowStock(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final itemsStr = low.take(3).map((p) => '${p.name} (${p.stock.toInt()} ${p.unit})').join(', ');

    return _buildReply(
      template: AssistantStrings.lowStock(low.length, itemsStr),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleExpiring(List<Product> products, ParseResult parseResult) async {
    final expiring = await productRepository.getExpiringProducts(10);
    if (expiring.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noExpiringProducts(10),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final now = DateTime.now();
    final top = expiring.first;
    final days = top.expiryDate != null ? top.expiryDate!.difference(now).inDays : 0;

    return _buildReply(
      template: AssistantStrings.expiringProducts(expiring.length, top.name, days),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleWhatToOrder(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final now = DateTime.now();

    final batch = reorderService.suggestOrders(products, saleItems, sales, now);
    if (batch.items.isEmpty) {
      return _buildReply(
        template: AssistantStrings.noReorderNeeded(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final topOrders = batch.items.take(3).map((e) => '${e.product.name} (order ${e.suggestedQuantity} ${e.product.unit})').join(', ');
    final draftOrderLabel = AssistantStrings.buttonDraftOrder().forLanguage(_currentLanguage);

    return _buildReply(
      template: AssistantStrings.whatToOrder(topOrders),
      kind: ReplyKind.info,
      actionButtons: [
        AssistantActionButton(
          label: draftOrderLabel,
          actionText: 'purchase draft ready pannu',
          isPrimary: true,
        ),
      ],
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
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
      return _buildReply(
        template: AssistantStrings.defaultSalesTip(),
        kind: ReplyKind.info,
        parseResult: parseResult,
      );
    }

    final top = suggestions.first;
    return _buildReply(
      template: AssistantStrings.salesTip(top.title, top.explanation),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleDailyReport(List<Product> products, ParseResult parseResult) async {
    final sales = await salesRepository.getAllSales();
    final saleItems = await salesRepository.watchAllSaleItems().first;
    final expenses = await expenseRepository.getAllExpenses();
    final now = DateTime.now();

    final report = analyticsService.dailyReport(products, saleItems, sales, expenses, now);

    return _buildReply(
      template: AssistantStrings.dailyReportSummary(
        report.revenue.toInt(),
        report.estimatedProfit.toInt(),
        report.lowStockAlerts.length,
      ),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  Future<AssistantReply> _handleProductStock(ParseResult parseResult, List<Product> products) async {
    final product = parseResult.entities.product ?? lastMentionedProduct;
    if (product == null) {
      return _buildReply(
        template: AssistantStrings.whichProductStockToCheck(),
        kind: ReplyKind.clarification,
        parseResult: parseResult,
      );
    }

    final fresh = await productRepository.getProductById(product.id) ?? product;

    return _buildReply(
      template: AssistantStrings.productStockDetails(
        fresh.name,
        fresh.stock.toInt(),
        fresh.unit,
        fresh.safetyStock.toInt(),
      ),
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
    return _buildReply(
      template: AssistantStrings.help(),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  AssistantReply _handleUnknown(ParseResult parseResult) {
    return _buildReply(
      template: AssistantStrings.unknown(),
      kind: ReplyKind.info,
      suggestedChips: AssistantStrings.suggestionChips(_currentLanguage),
      parseResult: parseResult,
    );
  }

  AssistantReply _buildReply({
    LocalizedText? template,
    String? text,
    required ReplyKind kind,
    List<AssistantActionButton> actionButtons = const [],
    List<String> suggestedChips = const [],
    ParseResult? parseResult,
    NavigationEvent? navigationEvent,
  }) {
    final effectiveText = template != null
        ? template.forLanguage(_currentLanguage)
        : (text ?? '');
    final effectiveSpoken = template != null
        ? template.forSpeech(_currentLanguage)
        : effectiveText;

    return AssistantReply(
      text: effectiveText,
      spokenText: TtsTextHelper.formatForSpeech(effectiveSpoken, _currentLanguage),
      localizedText: template,
      kind: kind,
      actionButtons: actionButtons,
      suggestedChips: suggestedChips.isNotEmpty
          ? suggestedChips
          : AssistantStrings.suggestionChips(_currentLanguage),
      parseTrace: parseResult,
      navigationEvent: navigationEvent,
    );
  }
}
