import '../../../data/database/app_database.dart';
import 'number_parser.dart';
import 'product_matcher.dart';
import 'unit_parser.dart';

class ParsedBillItem {
  final Product? product;
  final double quantity;
  final String? unit;
  final double confidence;
  final bool isAmbiguous;
  final List<ProductMatchCandidate> candidates;
  final String rawFragment;

  const ParsedBillItem({
    this.product,
    required this.quantity,
    this.unit,
    required this.confidence,
    this.isAmbiguous = false,
    this.candidates = const [],
    required this.rawFragment,
  });

  bool get hasResolvedProduct => product != null && !isAmbiguous;

  @override
  String toString() {
    return 'ParsedBillItem(product: ${product?.name}, qty: $quantity $unit, conf: ${confidence.toStringAsFixed(2)}, ambig: $isAmbiguous)';
  }
}

class MultiItemParseResult {
  final List<ParsedBillItem> items;
  final List<String> unresolvedFragments;

  const MultiItemParseResult({
    required this.items,
    this.unresolvedFragments = const [],
  });

  bool get isEmpty => items.isEmpty && unresolvedFragments.isEmpty;
  bool get hasUnresolved =>
      unresolvedFragments.isNotEmpty ||
      items.any((i) => i.isAmbiguous || !i.hasResolvedProduct);
}

class MultiItemParser {
  final ProductMatcher _productMatcher;

  MultiItemParser(List<Product> products)
      : _productMatcher = ProductMatcher(products);

  /// Parses multi-item utterances such as "2 sugar, oil 1, 3 biscuit"
  /// or "rendu sakkarai oru ennai" into a list of parsed bill items and unresolved fragments.
  MultiItemParseResult parse(String rawUtterance) {
    if (rawUtterance.trim().isEmpty) {
      return const MultiItemParseResult(items: [], unresolvedFragments: []);
    }

    // 1. Strip billing intro/action phrases
    String cleaned = rawUtterance.toLowerCase();
    cleaned = cleaned.replaceAll(
      RegExp(
        r'\b(bill-la\s+serthu|bill-la\s+podu|bill\s+podu|bill\s+edu|bill\s+item|bill\s+items|new\s+bill|create\s+bill|start\s+bill)\b',
      ),
      ' ',
    );
    cleaned = cleaned.replaceAll(RegExp(r'[\n;+]'), ',');

    // Conjunctions (handle Unicode Tamil script explicitly because \b fails on Tamil)
    cleaned = cleaned.replaceAll('மற்றும்', ',');
    cleaned = cleaned.replaceAll('அப்புறம்', ',');
    cleaned = cleaned.replaceAll('கூட', ',');
    cleaned = cleaned.replaceAll(
      RegExp(r'\b(and|matrum|aprom|apram|kooda)\b'),
      ',',
    );

    // 2. Split into segments by comma
    final rawSegments = cleaned
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    // 3. For each segment, further segment if multiple items exist without commas
    final fragments = <String>[];
    for (final segment in rawSegments) {
      fragments.addAll(_splitSegmentIntoItemFragments(segment));
    }

    final parsedItems = <ParsedBillItem>[];
    final unresolved = <String>[];

    // 4. Parse each fragment
    for (final fragment in fragments) {
      final trimmed = fragment.trim();
      if (trimmed.isEmpty) continue;

      final quantity = NumberParser.parseQuantity(trimmed) ?? 1.0;
      final unit = UnitParser.parseUnit(trimmed);
      final productMatch = _productMatcher.match(trimmed);

      if (productMatch.isAmbiguous) {
        parsedItems.add(
          ParsedBillItem(
            product: null,
            quantity: quantity,
            unit: unit,
            confidence: 0.5,
            isAmbiguous: true,
            candidates: productMatch.candidates,
            rawFragment: trimmed,
          ),
        );
      } else if (productMatch.bestMatch != null) {
        final conf = productMatch.candidates.isNotEmpty
            ? productMatch.candidates.first.score
            : 0.85;
        parsedItems.add(
          ParsedBillItem(
            product: productMatch.bestMatch,
            quantity: quantity,
            unit: unit ?? productMatch.bestMatch!.unit,
            confidence: conf,
            rawFragment: trimmed,
          ),
        );
      } else {
        // No product matched at all
        unresolved.add(trimmed);
      }
    }

    return MultiItemParseResult(
      items: parsedItems,
      unresolvedFragments: unresolved,
    );
  }

  /// Splits a continuous segment such as "2 sugar 1 oil 3 biscuit" or "sugar 2 oil 1"
  /// into distinct item fragments based on whether numbers precede or follow product names.
  List<String> _splitSegmentIntoItemFragments(String segment) {
    final tokens = segment.trim().split(RegExp(r'\s+'));
    if (tokens.length <= 2) {
      return [segment];
    }

    final fragments = <String>[];
    var currentItemTokens = <String>[];
    bool currentItemStartsWithNum = false;
    bool currentItemHasWord = false;
    bool currentItemHasNum = false;

    void startNewItem(String firstToken, bool isNum) {
      if (currentItemTokens.isNotEmpty) {
        fragments.add(currentItemTokens.join(' '));
      }
      currentItemTokens = [firstToken];
      currentItemStartsWithNum = isNum;
      currentItemHasNum = isNum;
      currentItemHasWord = !isNum;
    }

    for (int i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final isNum = NumberParser.isNumberToken(token);
      final isUnit = UnitParser.parseUnit(token) != null;

      if (currentItemTokens.isEmpty) {
        currentItemTokens.add(token);
        if (isNum) {
          currentItemStartsWithNum = true;
          currentItemHasNum = true;
        } else if (!isUnit) {
          currentItemStartsWithNum = false;
          currentItemHasWord = true;
        }
        continue;
      }

      if (isNum) {
        // Check if this number is a compound with previous token (e.g. "twenty five", "irubathi anju", "and half")
        final isCompound = _isNumberCompound(currentItemTokens.last, token);
        if (isCompound) {
          currentItemTokens.add(token);
          currentItemHasNum = true;
          continue;
        }

        // If current item started with a number AND already has a product word:
        // Pattern A: "2 sugar 1 oil" -> "1" is a new item!
        if (currentItemStartsWithNum && currentItemHasWord) {
          startNewItem(token, true);
          continue;
        }

        currentItemTokens.add(token);
        currentItemHasNum = true;
      } else if (isUnit) {
        currentItemTokens.add(token);
      } else {
        // Normal word (product name or attribute)
        // If current item started with words AND has already collected a number:
        // Pattern B: "sugar 2 oil 1" -> "oil" is a new item!
        if (!currentItemStartsWithNum && currentItemHasNum) {
          startNewItem(token, false);
          continue;
        }

        currentItemTokens.add(token);
        currentItemHasWord = true;
      }
    }

    if (currentItemTokens.isNotEmpty) {
      fragments.add(currentItemTokens.join(' '));
    }

    return fragments.isEmpty ? [segment] : fragments;
  }

  bool _isNumberCompound(String prevToken, String currToken) {
    final prev = prevToken
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\u0B80-\u0BFF]'), '');
    final curr = currToken
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\u0B80-\u0BFF]'), '');

    // English: "twenty five", etc.
    const englishTens = {
      'twenty',
      'thirty',
      'forty',
      'fifty',
      'sixty',
      'seventy',
      'eighty',
      'ninety',
    };
    if (englishTens.contains(prev)) return true;

    // Tamil prefixes: "irubathi", "muppathi", etc.
    const tamilTens = {
      'irubathi',
      'muppathi',
      'naarpathi',
      'aimbathi',
      'arubathi',
      'ezhubathi',
      'enpathi',
    };
    if (tamilTens.contains(prev)) return true;

    // Fractions: "and half", "half", "arai"
    if (curr == 'half' ||
        curr == 'arai' ||
        curr == 'ara' ||
        curr == 'quarter' ||
        curr == 'kaal') {
      return true;
    }

    return false;
  }
}
