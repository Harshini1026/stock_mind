import 'dart:math' as math;
import '../../../data/database/app_database.dart';
import 'fuzzy_matcher.dart';
import 'text_normalizer.dart';

class ProductMatchCandidate {
  final Product product;
  final String matchedNameOrAlias;
  final double score;

  const ProductMatchCandidate({
    required this.product,
    required this.matchedNameOrAlias,
    required this.score,
  });

  @override
  String toString() =>
      '${product.name} (matched "$matchedNameOrAlias", score ${score.toStringAsFixed(2)})';
}

class ProductMatchResult {
  final Product? bestMatch;
  final List<ProductMatchCandidate> candidates;
  final bool isAmbiguous;

  const ProductMatchResult({
    this.bestMatch,
    this.candidates = const [],
    this.isAmbiguous = false,
  });

  bool get hasMatch => bestMatch != null && !isAmbiguous;
}

class ProductMatcher {
  final List<Product> _products;

  const ProductMatcher(this._products);

  static const Set<String> _stopWords = {
    // Action verbs & transaction terms
    'sell',
    'sold',
    'vitten',
    'vithachu',
    'vithuten',
    'sale',
    'sales',
    'bill',
    'add',
    'vandhuchu',
    'vanginen',
    'serthu',
    'stock',
    'update',
    'set',
    'reset',

    // Unit tokens
    'packet',
    'packets',
    'pkt',
    'kg',
    'kilo',
    'litre',
    'piece',
    'nos',

    // Generic shop & period terms (English, Tanglish, Tamil)
    'today',
    'yesterday',
    'this',
    'week',
    'month',
    'items',
    'item',
    'and',
    'loss',
    'profit',
    'earnings',
    'income',
    'revenue',
    'total',
    'report',
    'low',
    'show',
    'tell',
    'me',
    'what',
    'how',
    'much',
    'my',
    'the',
    'is',
    'are',
    'of',
    'in',
    'on',
    'for',
    'at',
    'to',
    'give',
    'view',
    'check',
    'get',
    'any',
    'about',
    'details',
    'all',
    'summary',
    'count',
    'compare',
    'vs',
    'versus',
    'last',
    'past',
    'between',
    'no',
    'not',
    'with',
    'only',
    'please',
    'ready',
    'podu',
    'aakku',
    'maathu',
    'price',
    'rate',

    // Tanglish stopwords
    'innaiku',
    'nethu',
    'vaaram',
    'maasam',
    'indha',
    'pona',
    'labam',
    'laabam',
    'nashtam',
    'varumanam',
    'irukku',
    'iruka',
    'kaatu',
    'sollu',
    'enna',
    'evlo',
    'evalavu',
    'kudu',
    'paaru',
    'paakanum',
    'vilai',
    'vila',
    'solunga',
    'kaatunga',
    'kammi',
    'illa',
    'illai',

    // Tamil script stopwords
    'இன்று',
    'நேற்று',
    'இந்த',
    'வாரம்',
    'மாதம்',
    'விற்பனை',
    'சரக்கு',
    'இருப்பு',
    'பொருட்கள்',
    'பொருள்',
    'மற்றும்',
    'நஷ்டம்',
    'லாபம்',
    'வருமானம்',
    'மொத்தம்',
    'அறிக்கை',
    'குறைந்த',
    'காட்டு',
    'சொல்',
    'எனக்கு',
    'என்ன',
    'எப்படி',
    'எவ்வளவு',
    'என்',
    'இருக்கிறதா',
    'இருக்கிறது',
    'ஒப்பீடு',
    'விலை',
    'இல்லை',
    'கடந்த',
    'போன',

    // General numbers & filler
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'weather',
    'song',
    'cricket',
    'news',
    'time',
    'joke',
    'hello',
    'hi',
    'vanakkam',
    'it',
    'a',
    'an',
    'buy',
    'from',
    'supplier',
    'which',
    'product',
    'products',
    'collection',
    'tips',
    'margin',
    'fast',
    'moving',
    'slow',
    'dead',
    'shortage',
    'soon',
    'best',
    'seller',
    'top',
    'suggestions',
    'draft',
    'order',
    'purchase',
    'powder',
    'thool',
    'who',
    'prime',
    'minister',
    'date',
    'release',
    'cinema',
    'chennai',
    'our',
    'ours',
    'we',
    'us',
    'you',
    'your',
    'yours',
    'business',
    'trend',
    'general',
    'pacing',
    'performance',
    'shop',
  };

  /// Matches query against product names and aliases.
  ProductMatchResult match(String rawQuery) {
    if (_products.isEmpty || rawQuery.trim().isEmpty) {
      return const ProductMatchResult();
    }

    final normalizedQuery = TextNormalizer.normalize(rawQuery);
    final rawTokens = normalizedQuery.split(RegExp(r'\s+'));
    final queryTokens = rawTokens
        .where(
          (t) =>
              !_stopWords.contains(t) && !RegExp(r'^\d+(\.\d+)?$').hasMatch(t),
        )
        .toList();

    if (queryTokens.isEmpty) {
      return const ProductMatchResult();
    }

    final candidateList = <ProductMatchCandidate>[];

    for (final product in _products) {
      final allNames = <String>[product.name];
      if (product.aliases.isNotEmpty) {
        allNames.addAll(product.aliases.split(',').map((s) => s.trim()));
      }

      double maxProductScore = 0.0;
      String bestMatchedStr = product.name;

      for (final targetName in allNames) {
        if (targetName.isEmpty) continue;

        final normalizedTarget = TextNormalizer.normalize(targetName);
        final targetTokens = normalizedTarget.split(RegExp(r'\s+'));

        double score = 0.0;

        // Exact token match in query tokens (e.g. "sakkarai" in ["10", "sakkarai", "vitten"])
        if (queryTokens.contains(normalizedTarget) ||
            rawTokens.contains(normalizedTarget)) {
          score = 1.0;
        } else if (normalizedQuery == normalizedTarget) {
          score = 1.0;
        } else {
          final matchedCount = targetTokens
              .where((t) => queryTokens.contains(t))
              .length;
          if (matchedCount > 0) {
            // Fraction of target matched
            final ratio = matchedCount / targetTokens.length;
            score = 0.80 + (0.19 * ratio);
          } else {
            // Fuzzy token matching
            double tokenMaxScore = 0.0;
            for (final qToken in queryTokens) {
              if (qToken.length < 3) continue;
              for (final tToken in targetTokens) {
                if (tToken.length < 3) continue;
                if (qToken.length < 4 && tToken != qToken) continue;

                final sim = FuzzyMatcher.compositeSimilarity(qToken, tToken);
                final phonSim = FuzzyMatcher.compositeSimilarity(
                  TextNormalizer.toPhoneticCanonical(qToken),
                  TextNormalizer.toPhoneticCanonical(tToken),
                );

                final bestTokenScore = math.max(sim, phonSim);
                if (bestTokenScore > tokenMaxScore) {
                  tokenMaxScore = bestTokenScore;
                }
              }
            }

            if (tokenMaxScore >= 0.85) {
              score = tokenMaxScore;
            }
          }
        }

        if (score > maxProductScore) {
          maxProductScore = score;
          bestMatchedStr = targetName;
        }
      }

      // Keep candidates above strict 0.85 similarity threshold
      if (maxProductScore >= 0.85) {
        candidateList.add(
          ProductMatchCandidate(
            product: product,
            matchedNameOrAlias: bestMatchedStr,
            score: maxProductScore,
          ),
        );
      }
    }

    // Sort descending by score
    candidateList.sort((a, b) => b.score.compareTo(a.score));

    if (candidateList.isEmpty) {
      return const ProductMatchResult();
    }

    // Ambiguity detection:
    // Ambiguity occurs when top 2 distinct products both have strong matching (>= 0.88)
    // and are virtually identical in score (< 0.06 difference).
    // If top match is 0.95+ and second is < 0.95, it is unambiguous.
    if (candidateList.length >= 2) {
      final first = candidateList[0];
      final second = candidateList[1];
      if (first.product.id != second.product.id &&
          first.score >= 0.88 &&
          second.score >= 0.88 &&
          (first.score - second.score) < 0.06) {
        return ProductMatchResult(
          bestMatch: null,
          candidates: candidateList.take(3).toList(),
          isAmbiguous: true,
        );
      }
    }

    return ProductMatchResult(
      bestMatch: candidateList.first.product,
      candidates: candidateList.take(3).toList(),
      isAmbiguous: false,
    );
  }
}
