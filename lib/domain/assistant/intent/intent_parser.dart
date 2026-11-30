import 'dart:math' as math;
import '../../../data/database/app_database.dart';
import '../nlp/multi_item_parser.dart';
import '../nlp/number_parser.dart';
import '../nlp/product_matcher.dart';
import '../nlp/text_normalizer.dart';
import '../nlp/unit_parser.dart';
import 'intent_models.dart';

class IntentParser {
  final List<Product> _products;
  final ProductMatcher _productMatcher;

  IntentParser(List<Product> products)
      : _products = products,
        _productMatcher = ProductMatcher(products);

  /// Parses raw speech transcript into structured ParseResult with intent and entities.
  /// Parses raw speech transcript into structured ParseResult with intent and entities.
  ParseResult parse(
    String rawTranscript, {
    bool hasPendingConfirmation = false,
  }) {
    final cleanRaw = rawTranscript.trim();
    if (cleanRaw.isEmpty) {
      return const ParseResult(
        rawTranscript: '',
        normalizedText: '',
        intent: AssistantIntent.unknown,
        confidence: 0.0,
        confidenceLevel: ConfidenceLevel.low,
        entities: ParsedEntities(),
      );
    }

    final normalized = TextNormalizer.normalize(cleanRaw);
    final phonetic = TextNormalizer.toPhoneticCanonical(normalized);
    final tokens = normalized.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();

    // 1. Period & Comparison Detection
    String? period;
    String? comparisonPeriod;
    bool isComparison = false;

    String? extractPeriodToken(String s) {
      final text = s.toLowerCase();
      if (text.contains('this week') ||
          text.contains('current week') ||
          text.contains('indha vaaram') ||
          text.contains('இந்த வாரம்')) {
        return 'this_week';
      }
      if (text.contains('last week') ||
          text.contains('previous week') ||
          text.contains('pona vaaram') ||
          text.contains('கடந்த வாரம்')) {
        return 'last_week';
      }
      if (text.contains('this month') ||
          text.contains('current month') ||
          text.contains('indha maasam') ||
          text.contains('இந்த மாதம்')) {
        return 'this_month';
      }
      if (text.contains('last month') ||
          text.contains('previous month') ||
          text.contains('pona maasam') ||
          text.contains('கடந்த மாதம்')) {
        return 'last_month';
      }
      if (text.contains('last 7 days') ||
          text.contains('past 7 days') ||
          text.contains('7 days') ||
          text.contains('7 natkal') ||
          text.contains('7 நாட்கள்')) {
        return 'last_7_days';
      }
      if (text.contains('last 30 days') ||
          text.contains('past 30 days') ||
          text.contains('30 days') ||
          text.contains('30 natkal') ||
          text.contains('30 நாட்கள்')) {
        return 'last_30_days';
      }
      if (text.contains('yesterday') ||
          text.contains('nethu') ||
          text.contains('நேற்று')) {
        return 'yesterday';
      }
      if (text.contains('today') ||
          text.contains('innaiku') ||
          text.contains('இன்று')) {
        return 'today';
      }
      if (text.contains('week') ||
          text.contains('vaaram') ||
          text.contains('வாரம்')) {
        return 'this_week';
      }
      if (text.contains('month') ||
          text.contains('maasam') ||
          text.contains('மாதம்')) {
        return 'this_month';
      }
      return null;
    }

    final compRegex = RegExp(
      r'(?:compare|oppidu|ஒப்பீடு)\s+(.+?)\s+(?:with|to|and|vs|versus)\s+(.+)',
      caseSensitive: false,
    );
    final vsRegex = RegExp(r'(.+?)\s+(?:vs|versus)\s+(.+)', caseSensitive: false);

    final mComp = compRegex.firstMatch(normalized) ?? vsRegex.firstMatch(normalized);
    if (mComp != null) {
      final p1 = extractPeriodToken(mComp.group(1)!);
      final p2 = extractPeriodToken(mComp.group(2)!);
      if (p1 != null && p2 != null) {
        period = p1;
        comparisonPeriod = p2;
        isComparison = true;
      }
    }

    if (!isComparison) {
      period = extractPeriodToken(normalized);
    }

    // 2. Extract entities
    final quantity = NumberParser.parseQuantity(normalized);
    final unit = UnitParser.parseUnit(normalized);
    final productMatch = _productMatcher.match(cleanRaw);

    // Draft ID detection
    int? draftId;
    final draftMatch =
        RegExp(r'(?:draft|order)\s*#?\s*(\d+)').firstMatch(normalized);
    if (draftMatch != null) {
      draftId = int.tryParse(draftMatch.group(1)!);
    }

    final initialEntities = ParsedEntities(
      product: productMatch.bestMatch,
      quantity: quantity,
      unit: unit ?? productMatch.bestMatch?.unit,
      period: period,
      comparisonPeriod: comparisonPeriod,
      isComparison: isComparison,
      productAmbiguity: productMatch.isAmbiguous,
      productCandidates: productMatch.candidates,
      draftId: draftId,
    );

    // 3. Score all intents
    final scores = <AssistantIntent, double>{};
    for (final intent in AssistantIntent.values) {
      if (intent == AssistantIntent.unknown) continue;
      scores[intent] = _scoreIntent(
        intent,
        normalized,
        phonetic,
        tokens,
        initialEntities,
        productMatch,
        hasPendingConfirmation: hasPendingConfirmation,
      );
    }

    // Sort descending by score
    final sortedScores = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topEntry = sortedScores.first;
    final double bestScore = topEntry.value;
    AssistantIntent chosenIntent = topEntry.key;

    // 4. General topic product suppression:
    // When the top intent is a general topic, do NOT look for or assign a product!
    final isGeneralTopic = chosenIntent == AssistantIntent.todaySales ||
        chosenIntent == AssistantIntent.monthlyProfit ||
        chosenIntent == AssistantIntent.periodComparison ||
        chosenIntent == AssistantIntent.bestSeller ||
        chosenIntent == AssistantIntent.slowMovers ||
        chosenIntent == AssistantIntent.lowStock ||
        chosenIntent == AssistantIntent.expiringProducts ||
        chosenIntent == AssistantIntent.whatToOrder ||
        chosenIntent == AssistantIntent.salesTips ||
        chosenIntent == AssistantIntent.dailyReport;

    final assignedProduct = isGeneralTopic ? null : productMatch.bestMatch;
    final assignedCandidates =
        isGeneralTopic ? const <ProductMatchCandidate>[] : productMatch.candidates;

    // 5. Confidence Level Gate:
    // A rule result is "strong" (high confidence) ONLY IF:
    // - intent score is high (>= 0.75)
    // - AND required entities are present with strong scores!
    ConfidenceLevel confidenceLevel;
    if (bestScore >= 0.75) {
      bool isStrong = true;
      if (chosenIntent == AssistantIntent.recordSale ||
          chosenIntent == AssistantIntent.addStock ||
          chosenIntent == AssistantIntent.updateStock ||
          chosenIntent == AssistantIntent.productStock) {
        if (assignedProduct == null) {
          isStrong = false;
        } else if (chosenIntent != AssistantIntent.productStock && quantity == null) {
          isStrong = false;
        }
      } else if (chosenIntent == AssistantIntent.approveDraft ||
          chosenIntent == AssistantIntent.discardDraft) {
        if (draftId == null) {
          isStrong = false;
        }
      }

      if (isStrong) {
        confidenceLevel = ConfidenceLevel.high;
      } else {
        confidenceLevel = ConfidenceLevel.medium;
      }
    } else if (bestScore >= 0.45) {
      confidenceLevel = ConfidenceLevel.medium;
    } else {
      confidenceLevel = ConfidenceLevel.low;
      chosenIntent = AssistantIntent.unknown;
    }

    final alternatives = sortedScores
        .skip(1)
        .take(3)
        .map((e) => IntentScore(e.key, e.value))
        .toList();

    List<ParsedBillItem>? billItems;
    if (chosenIntent == AssistantIntent.createBill) {
      final multiParser = MultiItemParser(_products);
      final multiResult = multiParser.parse(cleanRaw);
      if (multiResult.items.isNotEmpty) {
        billItems = multiResult.items;
      }
    }

    final finalEntities = ParsedEntities(
      product: assignedProduct,
      quantity: initialEntities.quantity,
      unit: initialEntities.unit,
      period: initialEntities.period,
      comparisonPeriod: initialEntities.comparisonPeriod,
      isComparison: initialEntities.isComparison,
      productAmbiguity: isGeneralTopic ? false : initialEntities.productAmbiguity,
      productCandidates: assignedCandidates,
      billItems: billItems,
      draftId: initialEntities.draftId,
    );

    return ParseResult(
      rawTranscript: rawTranscript,
      normalizedText: normalized,
      intent: chosenIntent,
      confidence: bestScore,
      confidenceLevel: confidenceLevel,
      entities: finalEntities,
      alternativeIntents: alternatives,
      matchedCandidates: assignedCandidates,
    );
  }

  double _scoreIntent(
    AssistantIntent intent,
    String norm,
    String phon,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch, {
    bool hasPendingConfirmation = false,
  }) {
    switch (intent) {
      case AssistantIntent.confirmYes:
        return _scoreConfirmation(
          norm,
          isYes: true,
          hasPendingConfirmation: hasPendingConfirmation,
        );

      case AssistantIntent.confirmNo:
        return _scoreConfirmation(
          norm,
          isYes: false,
          hasPendingConfirmation: hasPendingConfirmation,
        );

      case AssistantIntent.cancel:
        return _scoreCancel(
          norm,
          tokens,
          hasPendingConfirmation: hasPendingConfirmation,
        );

      case AssistantIntent.help:
        return _scoreHelp(norm, tokens);

      case AssistantIntent.todaySales:
        return _scoreTodaySales(norm, tokens, entities);

      case AssistantIntent.monthlyProfit:
        return _scoreMonthlyProfit(norm, tokens, entities);

      case AssistantIntent.periodComparison:
        return _scorePeriodComparison(norm, tokens, entities);

      case AssistantIntent.bestSeller:
        return _scoreBestSeller(norm, tokens);

      case AssistantIntent.slowMovers:
        return _scoreSlowMovers(norm, tokens);

      case AssistantIntent.lowStock:
        return _scoreLowStock(norm, tokens);

      case AssistantIntent.expiringProducts:
        return _scoreExpiring(norm, tokens);

      case AssistantIntent.whatToOrder:
        return _scoreWhatToOrder(norm, tokens);

      case AssistantIntent.salesTips:
        return _scoreSalesTips(norm, tokens);

      case AssistantIntent.createPurchaseDraft:
        return _scoreCreatePurchaseDraft(norm, tokens);

      case AssistantIntent.approveDraft:
        return _scoreApproveDraft(norm, tokens);

      case AssistantIntent.discardDraft:
        return _scoreDiscardDraft(norm, tokens);

      case AssistantIntent.createBill:
        return _scoreCreateBill(norm, phon, tokens, entities);

      case AssistantIntent.dailyReport:
        return _scoreDailyReport(norm, tokens);

      case AssistantIntent.productStock:
        return _scoreProductStock(norm, tokens, entities, productMatch);

      case AssistantIntent.recordSale:
        return _scoreRecordSale(norm, tokens, entities, productMatch);

      case AssistantIntent.addStock:
        return _scoreAddStock(norm, tokens, entities, productMatch);

      case AssistantIntent.updateStock:
        return _scoreUpdateStock(norm, tokens, entities, productMatch);

      case AssistantIntent.unknown:
        return 0.0;
    }
  }

  double _scoreConfirmation(
    String norm, {
    required bool isYes,
    required bool hasPendingConfirmation,
  }) {
    final tokens =
        norm.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return 0.0;

    final yesWords = {
      'aama',
      'aam',
      'sari',
      'seri',
      'confirm',
      'yes',
      'yep',
      'yeah',
      'okay',
      'ok',
      'podu',
      'correct',
      'kandippa',
      'done',
      'aamaa',
      'right',
      'ஆம்',
      'சரி',
    };
    final noWords = {
      'illa',
      'illai',
      'venaam',
      'vendam',
      'vendaam',
      'no',
      'nope',
      'dont',
      'not',
      'இல்லை',
      'வேண்டாம்',
    };

    final targetWords = isYes ? yesWords : noWords;

    // Rule: Yes, no and cancel words count ONLY when a confirmation or clarification is pending,
    // OR when the whole utterance is one or two words that are exclusively yes or no words!
    // "no stock items" has 3 words including non-confirmation words, so it MUST NEVER trigger here.
    if (!hasPendingConfirmation) {
      if (tokens.length > 2) return 0.0;
      final allConfirm = tokens.every(
        (t) => yesWords.contains(t) || noWords.contains(t),
      );
      if (!allConfirm) return 0.0;
      if (tokens.any((t) => targetWords.contains(t))) return 0.95;
      return 0.0;
    }

    if (norm == 'cancel' || norm == 'stop' || norm == 'abort') return 0.0;
    if (norm.startsWith('dont') ||
        tokens.contains('dont') ||
        tokens.contains('no') ||
        tokens.contains('not') ||
        tokens.contains('illa') ||
        tokens.contains('vendam')) {
      return isYes ? 0.0 : 0.98;
    }

    int hits = 0;
    for (final token in tokens) {
      if (targetWords.contains(token)) hits++;
    }
    if (hits > 0) {
      return math.min(1.0, 0.75 + (hits * 0.15));
    }

    return 0.0;
  }

  double _scoreCancel(
    String norm,
    List<String> tokens, {
    required bool hasPendingConfirmation,
  }) {
    if (norm.contains('draft') || norm.contains('டிராஃப்ட்')) {
      return 0.0;
    }

    final cancelWords = {
      'cancel',
      'stop',
      'abort',
      'exit',
      'mudichu',
      'ரத்து',
    };

    // Rule: Cancel counts ONLY when a confirmation or clarification is pending,
    // or when the whole utterance is one or two words that are cancel words.
    if (!hasPendingConfirmation) {
      if (tokens.length > 2) return 0.0;
      if (!tokens.every((t) => cancelWords.contains(t))) return 0.0;
      return 0.98;
    }

    if (norm == 'cancel' ||
        norm == 'stop' ||
        norm == 'mudichu' ||
        norm == 'abort' ||
        norm == 'ரத்து') {
      return 1.0;
    }
    if (tokens.contains('cancel') ||
        tokens.contains('abort') ||
        tokens.contains('stop') ||
        tokens.contains('ரத்து')) {
      return 0.98;
    }
    return 0.0;
  }

  double _scoreHelp(String norm, List<String> tokens) {
    if (norm == 'help' || norm == 'commands' || norm == 'guide') return 1.0;
    if (norm.contains('enna panna mudiyum') ||
        norm.contains('how to use') ||
        norm.contains('epdi use')) {
      return 0.98;
    }
    if (tokens.contains('help') || tokens.contains('commands')) return 0.90;
    return 0.0;
  }

  double _scoreTodaySales(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
  ) {
    if (entities.isComparison) return 0.0;

    final hasSalesKeyword = norm.contains('sale') ||
        norm.contains('sales') ||
        norm.contains('collection') ||
        norm.contains('earning') ||
        norm.contains('earnings') ||
        norm.contains('revenue') ||
        norm.contains('income') ||
        norm.contains('vasool') ||
        norm.contains('varumanam') ||
        norm.contains('விற்பனை') ||
        norm.contains('வசூல்') ||
        norm.contains('வரவு') ||
        norm.contains('வருமானம்');

    if (!hasSalesKeyword) return 0.0;

    // Exclude action verbs with products (e.g. "sell 2 sugar")
    if ((norm.contains('sell') ||
            norm.contains('vithachu') ||
            norm.contains('podu')) &&
        entities.product != null) {
      return 0.0;
    }

    // Exclude profit/loss queries (handled by monthlyProfit)
    if (norm.contains('profit') ||
        norm.contains('loss') ||
        norm.contains('nashtam') ||
        norm.contains('labam') ||
        norm.contains('லாபம்') ||
        norm.contains('நஷ்டம்')) {
      return 0.0;
    }

    if (entities.period != null ||
        norm.contains('today') ||
        norm.contains('innaiku') ||
        norm.contains('week') ||
        norm.contains('vaaram') ||
        norm.contains('month') ||
        norm.contains('maasam') ||
        norm.contains('evlo') ||
        norm.contains('total') ||
        norm.contains('collection')) {
      return 0.98;
    }

    return 0.85;
  }

  double _scoreMonthlyProfit(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
  ) {
    if (entities.isComparison) return 0.0;

    final hasProfitLossKeyword = norm.contains('profit') ||
        norm.contains('loss') ||
        norm.contains('laabam') ||
        norm.contains('labam') ||
        norm.contains('nashtam') ||
        norm.contains('margin') ||
        norm.contains('லாபம்') ||
        norm.contains('நஷ்டம்') ||
        (norm.contains('loss') && norm.contains('earnings'));

    if (!hasProfitLossKeyword) return 0.0;

    return 0.98;
  }

  double _scorePeriodComparison(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
  ) {
    if (entities.isComparison &&
        entities.period != null &&
        entities.comparisonPeriod != null) {
      return 0.98;
    }
    if ((norm.contains('compare') ||
            norm.contains('vs') ||
            norm.contains('versus') ||
            norm.contains('oppidu') ||
            norm.contains('ஒப்பீடு')) &&
        (norm.contains('week') ||
            norm.contains('today') ||
            norm.contains('yesterday') ||
            norm.contains('month') ||
            norm.contains('vaaram') ||
            norm.contains('maasam'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreBestSeller(String norm, List<String> tokens) {
    if (norm.contains('best seller') ||
        norm.contains('best selling') ||
        norm.contains('top selling') ||
        norm.contains('top seller') ||
        norm.contains('romba sell aagudhu') ||
        norm.contains('adhigama sell') ||
        norm.contains('sells best') ||
        norm.contains('fast moving')) {
      return 0.98;
    }
    if ((norm.contains('best') ||
            norm.contains('top') ||
            norm.contains('adhigam')) &&
        (norm.contains('sell') ||
            norm.contains('item') ||
            norm.contains('product'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreSlowMovers(String norm, List<String> tokens) {
    if (norm.contains('slow mover') ||
        norm.contains('slow moving') ||
        norm.contains('vikkatha product') ||
        norm.contains('vikkatha item') ||
        norm.contains('pogatha item') ||
        norm.contains('pogatha product') ||
        norm.contains('dead stock')) {
      return 0.98;
    }
    if (norm.contains('slow') ||
        norm.contains('vikkatha') ||
        norm.contains('pogala')) {
      return 0.90;
    }
    return 0.0;
  }

  double _scoreLowStock(String norm, List<String> tokens) {
    if (norm.contains('low stock items') ||
        norm.contains('no stock items') ||
        norm.contains('low stock') ||
        norm.contains('no stock') ||
        norm.contains('out of stock') ||
        norm.contains('zero stock') ||
        norm.contains('shortage') ||
        norm.contains('kammi stock') ||
        norm.contains('stock kammi') ||
        norm.contains('kammiya irukku') ||
        norm.contains('stock illa') ||
        norm.contains('stock illadha') ||
        norm.contains('theera podhu') ||
        norm.contains('theera pogudhu') ||
        norm.contains('need restock') ||
        norm.contains('குறைந்த இருப்பு') ||
        norm.contains('இருப்பு இல்லாத')) {
      return 0.98;
    }
    if (norm.contains('stock') &&
        (norm.contains('kammi') ||
            norm.contains('low') ||
            norm.contains('no') ||
            norm.contains('illa'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreExpiring(String norm, List<String> tokens) {
    if (norm.contains('expire') ||
        norm.contains('expiring') ||
        norm.contains('expiry') ||
        norm.contains('seekiram expire') ||
        norm.contains('kaalavathi')) {
      return 0.98;
    }
    return 0.0;
  }

  double _scoreWhatToOrder(String norm, List<String> tokens) {
    if (norm.contains('what to order') ||
        norm.contains('what should i order') ||
        norm.contains('enna products order') ||
        norm.contains('enna order pannanum') ||
        norm.contains('reorder list') ||
        norm.contains('order list') ||
        norm.contains('reorder items') ||
        norm.contains('reorder suggestions') ||
        norm.contains('buy from supplier')) {
      return 0.98;
    }
    if (norm.contains('order') &&
        (norm.contains('enna') ||
            norm.contains('what') ||
            norm.contains('pannanum') ||
            norm.contains('items') ||
            norm.contains('item'))) {
      return 0.95;
    }
    if (norm.contains('reorder') && !norm.contains('draft')) return 0.90;
    return 0.0;
  }

  double _scoreSalesTips(String norm, List<String> tokens) {
    if (norm.contains('sales tips') ||
        norm.contains('increase sales') ||
        norm.contains('sales increase') ||
        norm.contains('sales increase panna') ||
        norm.contains('business tips') ||
        norm.contains('business suggestions') ||
        norm.contains('improve panna yosana') ||
        norm.contains('grow shop') ||
        norm.contains('yosana')) {
      return 0.98;
    }
    if (norm.contains('tips') || norm.contains('yosana')) return 0.90;
    return 0.0;
  }

  double _scoreCreatePurchaseDraft(String norm, List<String> tokens) {
    if (norm.contains('approve') ||
        norm.contains('confirm') ||
        norm.contains('discard') ||
        norm.contains('delete') ||
        norm.contains('cancel') ||
        norm.contains('reject')) {
      return 0.0;
    }
    if (norm.contains('draft ready') ||
        norm.contains('create draft') ||
        norm.contains('create the draft') ||
        norm.contains('create purchase draft') ||
        norm.contains('purchase draft') ||
        norm.contains('draft podu') ||
        norm.contains('draft create') ||
        norm.contains('generate draft') ||
        norm.contains('order draft') ||
        norm.contains('டிராஃப்ட் போடு') ||
        norm.contains('டிராஃப்ட் உருவாக்கு')) {
      return 0.98;
    }
    if (norm.contains('draft') || norm.contains('டிராஃப்ட்')) return 0.90;
    return 0.0;
  }

  double _scoreApproveDraft(String norm, List<String> tokens) {
    if (norm.contains('discard') ||
        norm.contains('cancel') ||
        norm.contains('delete') ||
        norm.contains('reject')) {
      return 0.0;
    }
    if (norm.contains('approve draft') ||
        norm.contains('draft approve') ||
        norm.contains('draft confirm') ||
        norm.contains('approve the draft') ||
        norm.contains('approve order') ||
        norm.contains('order approve') ||
        norm.contains('டிராஃப்ட் அப்ரூவ்') ||
        norm.contains('டிராஃப்ட் உறுதி')) {
      return 0.98;
    }
    if ((norm.contains('draft') ||
            norm.contains('டிராஃப்ட்') ||
            norm.contains('order')) &&
        (norm.contains('approve') ||
            norm.contains('confirm') ||
            norm.contains('அப்ரூவ்') ||
            norm.contains('உறுதி'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreDiscardDraft(String norm, List<String> tokens) {
    if (norm.contains('approve') || norm.contains('confirm')) {
      return 0.0;
    }
    if (norm.contains('discard draft') ||
        norm.contains('draft discard') ||
        norm.contains('cancel draft') ||
        norm.contains('draft cancel') ||
        norm.contains('delete draft') ||
        norm.contains('draft delete') ||
        norm.contains('reject draft') ||
        norm.contains('draft reject') ||
        norm.contains('discard order') ||
        norm.contains('டிராஃப்ட் ரத்து') ||
        norm.contains('டிராஃப்ட் கேன்சல்')) {
      return 0.98;
    }
    if ((norm.contains('draft') ||
            norm.contains('டிராஃப்ட்') ||
            norm.contains('order')) &&
        (norm.contains('discard') ||
            norm.contains('delete') ||
            norm.contains('reject') ||
            norm.contains('cancel') ||
            norm.contains('ரத்து'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreCreateBill(
    String norm,
    String phon,
    List<String> tokens,
    ParsedEntities entities,
  ) {
    if (norm.contains('bill pannu')) {
      return 0.0;
    }

    if (norm == 'bill' ||
        norm == 'new bill' ||
        norm == 'create bill' ||
        norm == 'create a bill' ||
        norm == 'start bill' ||
        norm == 'put bill' ||
        norm == 'billing' ||
        norm == 'billing screen' ||
        norm == 'open bill' ||
        norm == 'open billing' ||
        norm == 'bill open' ||
        norm == 'புது பில்' ||
        norm == 'பில் போடு' ||
        norm.contains('bill podu') ||
        norm.contains('bill podunga') ||
        norm.contains('new bill') ||
        norm.contains('create bill') ||
        norm.contains('create a bill') ||
        norm.contains('billing screen') ||
        norm.contains('open billing') ||
        norm.contains('billing open') ||
        norm.contains('பில் போடு') ||
        norm.contains('புது பில்')) {
      return 0.98;
    }

    if (norm.startsWith('bill ') || norm.endsWith(' bill')) {
      return 0.98;
    }

    if (norm.contains('bill')) {
      return 0.85;
    }

    return 0.0;
  }

  double _scoreDailyReport(String norm, List<String> tokens) {
    if (norm.contains('daily report') ||
        norm.contains('today report') ||
        norm.contains('innaiku report') ||
        norm.contains('daily summary')) {
      return 0.98;
    }
    if (norm.contains('report') &&
        (norm.contains('today') ||
            norm.contains('innaiku') ||
            norm.contains('daily'))) {
      return 0.95;
    }
    return 0.0;
  }

  double _scoreProductStock(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch,
  ) {
    if (entities.product == null && !productMatch.isAmbiguous) {
      return 0.0;
    }

    if (norm.contains('sell') ||
        norm.contains('sold') ||
        norm.contains('vitten') ||
        norm.contains('vithachu') ||
        norm.contains('add') ||
        norm.contains('vandhuchu') ||
        norm.contains('serthu') ||
        norm.contains('aakku') ||
        norm.contains('maathu') ||
        norm.contains('update')) {
      return 0.0;
    }

    if (norm.contains('evlo irukku') ||
        norm.contains('stock evlo') ||
        norm.contains('stock enna') ||
        norm.contains('how much') ||
        norm.contains('balance') ||
        norm.contains('irukka') ||
        norm.contains('stock')) {
      return 0.98;
    }

    return 0.50;
  }

  double _scoreRecordSale(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch,
  ) {
    if (norm == 'bill' ||
        norm == 'new bill' ||
        norm == 'create bill' ||
        norm == 'create a bill' ||
        norm == 'start bill' ||
        norm == 'put bill' ||
        norm == 'billing' ||
        norm == 'billing screen' ||
        norm.startsWith('bill ') ||
        norm.endsWith(' bill') ||
        norm.contains('bill podu') ||
        norm.contains('bill podunga') ||
        norm.contains('new bill') ||
        norm.contains('create bill') ||
        norm.contains('create a bill') ||
        norm.contains('open billing') ||
        norm.contains('பில் போடு') ||
        norm.contains('புது பில்')) {
      return 0.0;
    }

    if (norm.contains('today') ||
        norm.contains('innaiku') ||
        norm.contains('best') ||
        norm.contains('top') ||
        norm.contains('tips') ||
        norm.contains('yosana') ||
        norm.contains('how') ||
        norm.contains('which') ||
        norm.contains('increase') ||
        norm.contains('improve')) {
      return 0.0;
    }

    double score = 0.0;
    final hasSaleVerb =
        norm.contains('sell') ||
        norm.contains('sold') ||
        norm.contains('vitten') ||
        norm.contains('vithachu') ||
        norm.contains('vithuten') ||
        norm.contains('vithachi') ||
        norm.contains('vithutten') ||
        norm.contains('sale aayiduchu') ||
        norm.contains('sell aayiduchu') ||
        norm.contains('sale') ||
        norm.contains('bill');

    if (hasSaleVerb) {
      if (entities.product != null || productMatch.isAmbiguous) {
        score = 0.90;
        if (entities.quantity != null) score = 0.98;
      } else if (entities.quantity != null) {
        score = 0.70;
      }
    } else if (entities.product != null && entities.quantity != null) {
      score = 0.75;
    }

    return math.min(1.0, score);
  }

  double _scoreAddStock(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch,
  ) {
    if (norm.contains('laabam') ||
        norm.contains('profit') ||
        norm.contains('margin')) {
      return 0.0;
    }

    double score = 0.0;
    final hasAddVerb =
        norm.contains('add') ||
        norm.contains('vandhuchu') ||
        norm.contains('vanthuchu') ||
        norm.contains('vandhadhu') ||
        norm.contains('received') ||
        norm.contains('serthu') ||
        norm.contains('vanginen') ||
        norm.contains('inward');

    if (hasAddVerb) {
      score = 0.85;
      if (entities.product != null || productMatch.isAmbiguous) score += 0.10;
      if (entities.quantity != null) score += 0.05;
    }

    return math.min(1.0, score);
  }

  double _scoreUpdateStock(
    String norm,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch,
  ) {
    double score = 0.0;
    final hasUpdateVerb =
        norm.contains('aakku') ||
        norm.contains('maathu') ||
        norm.contains('set') ||
        norm.contains('update') ||
        norm.contains('reset');

    if (hasUpdateVerb && norm.contains('stock')) {
      score = 0.95;
      if (entities.product != null || productMatch.isAmbiguous) score = 0.98;
    } else if (hasUpdateVerb &&
        entities.product != null &&
        entities.quantity != null) {
      score = 0.90;
    }

    return math.min(1.0, score);
  }
}
