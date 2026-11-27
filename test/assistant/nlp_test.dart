import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/assistant/nlp/fuzzy_matcher.dart';
import 'package:stock_mind/domain/assistant/nlp/number_parser.dart';
import 'package:stock_mind/domain/assistant/nlp/product_matcher.dart';
import 'package:stock_mind/domain/assistant/nlp/text_normalizer.dart';
import 'package:stock_mind/domain/assistant/nlp/unit_parser.dart';

void main() {
  group('TextNormalizer Tests', () {
    test('normalizes lowercase, collapses repeated letters and cleans punctuation', () {
      expect(TextNormalizer.normalize('Selllll 10 Sugar!!!'), equals('sell 10 sugar'));
      expect(TextNormalizer.normalize('Riceeeeeee packeet'), equals('ricee packeet'));
      expect(TextNormalizer.normalize('What to order???'), equals('what to order'));
    });

    test('replaces Tamil script with canonical tokens', () {
      final normalized = TextNormalizer.normalize('சர்க்கரை 10 பாக்கெட் விற்றது');
      expect(normalized, contains('sugar'));
      expect(normalized, contains('10'));
      expect(normalized, contains('packet'));
      expect(normalized, contains('sell'));
    });

    test('phonetic canonical forms handle Tanglish variations', () {
      expect(TextNormalizer.toPhoneticCanonical('sakkarai'),
          equals(TextNormalizer.toPhoneticCanonical('sakkara')));
      expect(TextNormalizer.toPhoneticCanonical('dhoordal'),
          equals(TextNormalizer.toPhoneticCanonical('toordal')));
    });
  });

  group('FuzzyMatcher Tests', () {
    test('computes exact and close similarity', () {
      expect(FuzzyMatcher.compositeSimilarity('sugar', 'sugar'), equals(1.0));
      expect(FuzzyMatcher.compositeSimilarity('sugr', 'sugar'), greaterThan(0.8));
      expect(FuzzyMatcher.compositeSimilarity('sakkarai', 'sakrei'), greaterThan(0.7));
      expect(FuzzyMatcher.compositeSimilarity('rice', 'coffee'), lessThan(0.5));
    });
  });

  group('NumberParser Tests', () {
    test('parses digits and decimals', () {
      expect(NumberParser.parseQuantity('sell 10 sugar'), equals(10.0));
      expect(NumberParser.parseQuantity('5.5 kg rice'), equals(5.5));
      expect(NumberParser.parseQuantity('only 1 packet'), equals(1.0));
    });

    test('parses English number words and compounds', () {
      expect(NumberParser.parseQuantity('ten packets'), equals(10.0));
      expect(NumberParser.parseQuantity('twenty five dal'), equals(25.0));
      expect(NumberParser.parseQuantity('one and half kg'), equals(1.5));
    });

    test('parses Tamil number words and compounds in Latin script', () {
      expect(NumberParser.parseQuantity('onnu packet sugar'), equals(1.0));
      expect(NumberParser.parseQuantity('rendu kilo arisi'), equals(2.0));
      expect(NumberParser.parseQuantity('moonu litre oil'), equals(3.0));
      expect(NumberParser.parseQuantity('naalu packet tea'), equals(4.0));
      expect(NumberParser.parseQuantity('anju biscuit'), equals(5.0));
      expect(NumberParser.parseQuantity('pathu sugar'), equals(10.0));
      expect(NumberParser.parseQuantity('pannirandu soap'), equals(12.0));
      expect(NumberParser.parseQuantity('pathinaindhu dal'), equals(15.0));
      expect(NumberParser.parseQuantity('irubathi anju packets'), equals(25.0));
      expect(NumberParser.parseQuantity('nooru rice'), equals(100.0));
    });

    test('parses Tamil script numbers', () {
      expect(NumberParser.parseQuantity('பத்து பாக்கெட் சர்க்கரை'), equals(10.0));
      expect(NumberParser.parseQuantity('ஐந்து கிலோ அரிசி'), equals(5.0));
      expect(NumberParser.parseQuantity('இரண்டு லிட்டர் எண்ணெய்'), equals(2.0));
    });

    test('parses fractions (half/ara/quarter/kaal)', () {
      expect(NumberParser.parseQuantity('half kg sugar'), equals(0.5));
      expect(NumberParser.parseQuantity('ara kilo arisi'), equals(0.5));
      expect(NumberParser.parseQuantity('kaal kilo tea'), equals(0.25));
    });

    test('returns null when no quantity present', () {
      expect(NumberParser.parseQuantity('sugar stock evlo?'), isNull);
      expect(NumberParser.parseQuantity('today sales details'), isNull);
    });
  });

  group('UnitParser Tests', () {
    test('parses packets, kg, litre, and piece across English, Tanglish, and Tamil', () {
      expect(UnitParser.parseUnit('10 packet sugar'), equals('packet'));
      expect(UnitParser.parseUnit('5 pkts biscuit'), equals('packet'));
      expect(UnitParser.parseUnit('2 kilo arisi'), equals('kg'));
      expect(UnitParser.parseUnit('10 kgs wheat'), equals('kg'));
      expect(UnitParser.parseUnit('3 ltr ennai'), equals('litre'));
      expect(UnitParser.parseUnit('5 piece soap'), equals('piece'));
      expect(UnitParser.parseUnit('5 nos soap'), equals('piece'));
      expect(UnitParser.parseUnit('சர்க்கரை பாக்கெட்'), equals('packet'));
      expect(UnitParser.parseUnit('அரிசி கிலோ'), equals('kg'));
    });

    test('returns null when no unit specified', () {
      expect(UnitParser.parseUnit('10 sugar'), isNull);
    });
  });

  group('ProductMatcher Tests', () {
    final mockProducts = [
      const Product(
        id: 1,
        name: 'White Refined Sugar',
        aliases: 'sugar,sakkarai,seeni,sakkara',
        unit: 'kg',
        sellingPrice: 46.0,
        costPrice: 40.0,
        stock: 50.0,
        safetyStock: 15.0,
        supplierDeliveryDays: 2,
        category: 'Staples',
      ),
      const Product(
        id: 2,
        name: 'Ponni Boiled Rice',
        aliases: 'rice,arisi,ponni rice,puzhungal arisi',
        unit: 'kg',
        sellingPrice: 60.0,
        costPrice: 52.0,
        stock: 120.0,
        safetyStock: 30.0,
        supplierDeliveryDays: 3,
        category: 'Grains',
      ),
      const Product(
        id: 3,
        name: 'Gold Winner Sunflower Oil',
        aliases: 'oil,sunflower oil,ennai,suryagandhi ennai,gold winner',
        unit: 'litre',
        sellingPrice: 145.0,
        costPrice: 130.0,
        stock: 45.0,
        safetyStock: 15.0,
        supplierDeliveryDays: 2,
        category: 'Oils',
      ),
      const Product(
        id: 4,
        name: 'Tata Salt',
        aliases: 'salt,uppu,tata salt,kal uppu',
        unit: 'packet',
        sellingPrice: 28.0,
        costPrice: 24.0,
        stock: 60.0,
        safetyStock: 20.0,
        supplierDeliveryDays: 1,
        category: 'Staples',
      ),
    ];

    late ProductMatcher matcher;

    setUp(() {
      matcher = ProductMatcher(mockProducts);
    });

    test('matches exact English names and aliases', () {
      final res1 = matcher.match('10 sugar packets');
      expect(res1.hasMatch, isTrue);
      expect(res1.bestMatch!.name, equals('White Refined Sugar'));

      final res2 = matcher.match('sold 5 rice');
      expect(res2.hasMatch, isTrue);
      expect(res2.bestMatch!.name, equals('Ponni Boiled Rice'));
    });

    test('matches Tamil aliases in Latin script: sakkarai, seeni, arisi, ennai, uppu', () {
      expect(matcher.match('10 sakkarai vitten').bestMatch!.name, equals('White Refined Sugar'));
      expect(matcher.match('seeni evlo irukku').bestMatch!.name, equals('White Refined Sugar'));
      expect(matcher.match('20 arisi vandhuchu').bestMatch!.name, equals('Ponni Boiled Rice'));
      expect(matcher.match('3 litre ennai').bestMatch!.name, equals('Gold Winner Sunflower Oil'));
      expect(matcher.match('uppu stock evlo').bestMatch!.name, equals('Tata Salt'));
    });

    test('matches Tamil script keywords', () {
      expect(matcher.match('சர்க்கரை 10 விற்றது').bestMatch!.name, equals('White Refined Sugar'));
      expect(matcher.match('அரிசி இருப்பு என்ன').bestMatch!.name, equals('Ponni Boiled Rice'));
      expect(matcher.match('எண்ணெய் 5 லிட்டர்').bestMatch!.name, equals('Gold Winner Sunflower Oil'));
    });

    test('matches noisy / misspelled speech recognizer text', () {
      expect(matcher.match('sugr ten packet').bestMatch!.name, equals('White Refined Sugar'));
      expect(matcher.match('sakkarei ten').bestMatch!.name, equals('White Refined Sugar'));
      expect(matcher.match('gld winer oil').bestMatch!.name, equals('Gold Winner Sunflower Oil'));
    });

    test('detects ambiguous products when query is too close between two items', () {
      final ambiguityProducts = [
        const Product(
          id: 10,
          name: 'Tata Tea Gold',
          aliases: 'tea,tata tea',
          unit: 'packet',
          sellingPrice: 120.0,
          costPrice: 100.0,
          stock: 20.0,
          safetyStock: 5.0,
          supplierDeliveryDays: 2,
          category: 'Beverages',
        ),
        const Product(
          id: 11,
          name: 'Tata Tea Premium',
          aliases: 'tea,premium tea',
          unit: 'packet',
          sellingPrice: 110.0,
          costPrice: 95.0,
          stock: 20.0,
          safetyStock: 5.0,
          supplierDeliveryDays: 2,
          category: 'Beverages',
        ),
      ];

      final ambigMatcher = ProductMatcher(ambiguityProducts);
      final res = ambigMatcher.match('tea packet');
      expect(res.isAmbiguous, isTrue);
      expect(res.candidates.length, greaterThanOrEqualTo(2));
    });
  });
}
