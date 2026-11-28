import 'dart:math' as math;
import '../../../data/database/app_database.dart';
import '../nlp/fuzzy_matcher.dart';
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
  ParseResult parse(String rawTranscript) {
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
    final tokens = normalized.split(RegExp(r'\s+'));

    // 1. Extract entities first
    final quantity = NumberParser.parseQuantity(normalized);
    final unit = UnitParser.parseUnit(normalized);
    final productMatch = _productMatcher.match(cleanRaw);

    // Period detection
    String? period;
    if (normalized.contains('innaiku') ||
        normalized.contains('today') ||
        normalized.contains('இன்று')) {
      period = 'today';
    } else if (normalized.contains('nethu') ||
        normalized.contains('yesterday') ||
        normalized.contains('நேற்று')) {
      period = 'yesterday';
    } else if (normalized.contains('month') ||
        normalized.contains('maasam') ||
        normalized.contains('மாதம்')) {
      period = 'month';
    } else if (normalized.contains('week') || normalized.contains('vaaram')) {
      period = 'week';
    }

    // Draft ID detection
    int? draftId;
    final draftMatch =
        RegExp(r'(?:draft|order)\s*#?\s*(\d+)').firstMatch(normalized);
    if (draftMatch != null) {
      draftId = int.tryParse(draftMatch.group(1)!);
    }

    final entities = ParsedEntities(
      product: productMatch.bestMatch,
      quantity: quantity,
      unit: unit ?? productMatch.bestMatch?.unit,
      period: period,
      productAmbiguity: productMatch.isAmbiguous,
      productCandidates: productMatch.candidates,
      draftId: draftId,
    );

    // 2. Score all intents
    final scores = <AssistantIntent, double>{};
    for (final intent in AssistantIntent.values) {
      if (intent == AssistantIntent.unknown) continue;
      scores[intent] = _scoreIntent(
        intent,
        normalized,
        phonetic,
        tokens,
        entities,
        productMatch,
      );
    }

    // Sort descending by score
    final sortedScores = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topEntry = sortedScores.first;
    final double bestScore = topEntry.value;
    AssistantIntent chosenIntent = topEntry.key;

    // Confidence level categorization
    ConfidenceLevel confidenceLevel;
    if (bestScore >= 0.72) {
      confidenceLevel = ConfidenceLevel.high;
    } else if (bestScore >= 0.42) {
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
      product: entities.product,
      quantity: entities.quantity,
      unit: entities.unit,
      period: entities.period,
      productAmbiguity: entities.productAmbiguity,
      productCandidates: entities.productCandidates,
      billItems: billItems,
      draftId: entities.draftId,
    );

    return ParseResult(
      rawTranscript: rawTranscript,
      normalizedText: normalized,
      intent: chosenIntent,
      confidence: bestScore,
      confidenceLevel: confidenceLevel,
      entities: finalEntities,
      alternativeIntents: alternatives,
      matchedCandidates: productMatch.candidates,
    );
  }

  double _scoreIntent(
    AssistantIntent intent,
    String norm,
    String phon,
    List<String> tokens,
    ParsedEntities entities,
    ProductMatchResult productMatch,
  ) {
    switch (intent) {
      case AssistantIntent.confirmYes:
        return _scoreConfirmation(norm, isYes: true);

      case AssistantIntent.confirmNo:
        return _scoreConfirmation(norm, isYes: false);

      case AssistantIntent.cancel:
        return _scoreCancel(norm, tokens);

      case AssistantIntent.help:
        return _scoreHelp(norm, tokens);

      case AssistantIntent.todaySales:
        return _scoreTodaySales(norm, tokens, entities);

      case AssistantIntent.monthlyProfit:
        return _scoreMonthlyProfit(norm, tokens);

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

  double _scoreConfirmation(String norm, {required bool isYes}) {
    final tokens = norm.split(RegExp(r'\s+'));
    if (tokens.isEmpty) return 0.0;

    if (norm.contains('bill') ||
        norm.contains('பில்') ||
        norm.contains('draft') ||
        norm.contains('டிராஃப்ட்')) {
      return 0.0;
    }

    if (norm == 'cancel' || norm == 'stop' || norm == 'abort') return 0.0;
    if (norm.startsWith('dont') || tokens.contains('dont')) {
      return isYes ? 0.0 : 0.98;
    }

    final yesWords = {
      'aama',
      'aam',
      'sari',
      'seri',
      'confirm',
      'yes',
      'okay',
      'ok',
      'podu',
      'correct',
      'kandippa',
      'done',
      'aamaa',
      'right',
    };
    final noWords = {
      'illa',
      'illai',
      'venaam',
      'vendam',
      'vendaam',
      'no',
      'dont',
      'not'
    };

    final targetWords = isYes ? yesWords : noWords;

    // Single word exact match: "aama", "sari", "yes", "illa", "no"
    if (tokens.length == 1) {
      if (targetWords.contains(tokens.first)) return 1.0;
      for (final w in targetWords) {
        if (FuzzyMatcher.compositeSimilarity(tokens.first, w) >= 0.85) {
          return 0.90;
        }
      }
    }

    // Multi-word starting or ending with confirmation word
    int hits = 0;
    for (final token in tokens) {
      if (targetWords.contains(token)) hits++;
    }
    if (hits > 0) {
      return math.min(1.0, 0.70 + (hits * 0.15));
    }

    return 0.0;
  }

  double _scoreCancel(String norm, List<String> tokens) {
    if (norm.contains('draft') || norm.contains('டிராஃப்ட்')) {
      return 0.0;
    }
    if (norm == 'cancel' ||
        norm == 'stop' ||
        norm == 'mudichu' ||
        norm == 'abort') {
      return 1.0;
    }
    if (tokens.contains('cancel') ||
        tokens.contains('abort') ||
        tokens.contains('stop')) {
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
    if (norm.contains('evlo sales aachu') ||
        norm.contains('today sales') ||
        norm.contains('todays sales') ||
        norm.contains('innaiku sales') ||
        norm.contains('sales today') ||
        norm.contains('today collection') ||
        norm.contains('innaiku collection') ||
        norm.contains('collection evlo') ||
        norm.contains('vasool') ||
        (norm.contains('today') &&
            (norm.contains('sale') || norm.contains('collection'))) ||
        (norm.contains('todays') &&
            (norm.contains('sale') || norm.contains('collection'))) ||
        (norm.contains('innaiku') &&
            (norm.contains('sale') || norm.contains('collection')))) {
      if (entities.product == null) {
        return 0.98;
      }
      return 0.85;
    }
    return 0.0;
  }

  double _scoreMonthlyProfit(String norm, List<String> tokens) {
    if (norm.contains('month profit') ||
        norm.contains('monthly profit') ||
        norm.contains('indha month profit') ||
        norm.contains('indha maasam laabam') ||
        norm.contains('this month profit') ||
        norm.contains('profit this month') ||
        norm.contains('indha maasa margin') ||
        norm.contains('laabam vandhadhu') ||
        norm.contains('maasa margin')) {
      return 0.98;
    }
    if (norm.contains('profit') ||
        norm.contains('laabam') ||
        norm.contains('margin')) {
      double score = 0.70;
      if (norm.contains('month') ||
          norm.contains('maasam') ||
          norm.contains('maasa')) {
        score += 0.28;
      }
      return math.min(1.0, score);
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
    if (norm.contains('low stock') ||
        norm.contains('stock kammi') ||
        norm.contains('kammi stock') ||
        norm.contains('kammiya irukku') ||
        norm.contains('shortage') ||
        norm.contains('theera podhu')) {
      return 0.98;
    }
    if (norm.contains('stock') && norm.contains('kammi')) return 0.95;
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

    return 0.80;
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
