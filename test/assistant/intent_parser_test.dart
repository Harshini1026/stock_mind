import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/domain/assistant/intent/intent_models.dart';
import 'package:stock_mind/domain/assistant/intent/intent_parser.dart';

void main() {
  final testProducts = [
    const Product(
      id: 1,
      name: 'Ponni Boiled Rice',
      aliases: 'rice,arisi,ponni arisi,sona masoori,chawal',
      unit: 'kg',
      sellingPrice: 60.0,
      costPrice: 50.0,
      stock: 140.0,
      safetyStock: 40.0,
      supplierDeliveryDays: 2,
      category: 'Staples',
    ),
    const Product(
      id: 2,
      name: 'White Refined Sugar',
      aliases: 'sugar,sakkarai,seeni,white sugar,cheeni',
      unit: 'kg',
      sellingPrice: 46.0,
      costPrice: 40.0,
      stock: 85.0,
      safetyStock: 25.0,
      supplierDeliveryDays: 1,
      category: 'Staples',
    ),
    const Product(
      id: 3,
      name: 'Gold Winner Sunflower Oil',
      aliases: 'sunflower oil,oil,ennai,suriyaganthi ennai,gold winner',
      unit: 'litre',
      sellingPrice: 145.0,
      costPrice: 125.0,
      stock: 65.0,
      safetyStock: 20.0,
      supplierDeliveryDays: 2,
      category: 'Oils',
    ),
    const Product(
      id: 4,
      name: 'Toor Dal',
      aliases: 'toor dal,tuvaram paruppu,paruppu,arhar dal',
      unit: 'kg',
      sellingPrice: 168.0,
      costPrice: 145.0,
      stock: 50.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 2,
      category: 'Pulses',
    ),
    const Product(
      id: 5,
      name: 'Tata Crystal Salt',
      aliases: 'salt,uppu,kal uppu,tata salt,namak',
      unit: 'packet',
      sellingPrice: 25.0,
      costPrice: 20.0,
      stock: 40.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 1,
      category: 'Staples',
    ),
    const Product(
      id: 6,
      name: 'Chakra Gold Tea Powder',
      aliases: 'tea,tea powder,chai,theylai,chakra gold',
      unit: 'packet',
      sellingPrice: 110.0,
      costPrice: 90.0,
      stock: 35.0,
      safetyStock: 12.0,
      supplierDeliveryDays: 2,
      category: 'Beverages',
    ),
    const Product(
      id: 7,
      name: 'Parle-G Glucose Biscuits',
      aliases: 'biscuits,biscuit,parle g,cookies,biskut',
      unit: 'packet',
      sellingPrice: 30.0,
      costPrice: 24.0,
      stock: 55.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 1,
      category: 'Snacks',
    ),
    const Product(
      id: 8,
      name: 'Aashirvaad Shudh Chakki Atta',
      aliases: 'wheat flour,atta,godhumai maavu,wheat,flour',
      unit: 'packet',
      sellingPrice: 245.0,
      costPrice: 210.0,
      stock: 30.0,
      safetyStock: 10.0,
      supplierDeliveryDays: 2,
      category: 'Staples',
    ),
    const Product(
      id: 9,
      name: 'Aavin Toned Milk',
      aliases: 'milk,paal,milk packet,aavin,doodh',
      unit: 'packet',
      sellingPrice: 30.0,
      costPrice: 26.0,
      stock: 22.0,
      safetyStock: 10.0,
      supplierDeliveryDays: 1,
      category: 'Dairy',
    ),
    const Product(
      id: 10,
      name: 'Hamam Herbal Neem Soap',
      aliases: 'soap,bath soap,hamam,neem soap,sabun',
      unit: 'piece',
      sellingPrice: 40.0,
      costPrice: 32.0,
      stock: 42.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 2,
      category: 'Personal Care',
    ),
    const Product(
      id: 11,
      name: 'Surf Excel Easy Wash',
      aliases: 'detergent,surf excel,washing powder,salavai thool,rin',
      unit: 'packet',
      sellingPrice: 120.0,
      costPrice: 95.0,
      stock: 4.0,
      safetyStock: 10.0,
      supplierDeliveryDays: 2,
      category: 'Household Care',
    ),
    const Product(
      id: 12,
      name: 'Aachi Turmeric Powder',
      aliases: 'turmeric powder,manjal thool,haldi,manjal,aachi',
      unit: 'packet',
      sellingPrice: 35.0,
      costPrice: 27.0,
      stock: 5.0,
      safetyStock: 12.0,
      supplierDeliveryDays: 3,
      category: 'Spices',
    ),
    const Product(
      id: 13,
      name: "Narasu's Filter Coffee Powder",
      aliases: 'coffee powder,kapi thool,filter coffee,bru,narasus',
      unit: 'packet',
      sellingPrice: 95.0,
      costPrice: 75.0,
      stock: 3.0,
      safetyStock: 8.0,
      supplierDeliveryDays: 2,
      category: 'Beverages',
    ),
    const Product(
      id: 14,
      name: 'Maggi 2-Minute Masala Noodles',
      aliases: 'noodles,maggi,instant noodles,sevai',
      unit: 'packet',
      sellingPrice: 15.0,
      costPrice: 12.0,
      stock: 95.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 2,
      category: 'Instant Food',
    ),
    const Product(
      id: 15,
      name: 'Bingo Potato Chips',
      aliases: 'chips,bingo,mad angles,lays,crisps,wafers',
      unit: 'packet',
      sellingPrice: 20.0,
      costPrice: 16.0,
      stock: 85.0,
      safetyStock: 15.0,
      supplierDeliveryDays: 2,
      category: 'Snacks',
    ),
  ];

  late IntentParser parser;

  setUp(() {
    parser = IntentParser(testProducts);
  });

  group('IntentParser 150+ Utterance Fixture Evaluation', () {
    test('evaluates test/fixtures/utterances.json with high accuracy', () {
      final file = File('test/fixtures/utterances.json');
      expect(file.existsSync(), isTrue, reason: 'utterances.json fixture must exist');

      final content = file.readAsStringSync();
      final List<dynamic> jsonList = jsonDecode(content);
      expect(jsonList.length, greaterThanOrEqualTo(150),
          reason: 'Must contain at least 150 labelled utterances');

      int totalUtterances = jsonList.length;
      int passedIntents = 0;
      int passedProducts = 0;
      int expectedProductChecks = 0;
      int passedQuantities = 0;
      int expectedQuantityChecks = 0;

      final failures = <String>[];

      for (int i = 0; i < jsonList.length; i++) {
        final item = jsonList[i] as Map<String, dynamic>;
        final text = item['text'] as String;
        final expectedIntent = item['expectedIntent'] as String;
        final expectedProduct = item['expectedProduct'] as String?;
        final expectedQuantity = (item['expectedQuantity'] as num?)?.toDouble();

        final result = parser.parse(text);

        bool intentPassed = result.intent.name == expectedIntent;
        if (intentPassed) {
          passedIntents++;
        } else {
          failures.add('[$i] "$text" -> Expected intent "$expectedIntent", got "${result.intent.name}" (confidence: ${result.confidence.toStringAsFixed(2)})');
        }

        if (expectedProduct != null) {
          expectedProductChecks++;
          if (result.entities.product?.name == expectedProduct) {
            passedProducts++;
          } else {
            failures.add('[$i] "$text" -> Expected product "$expectedProduct", got "${result.entities.product?.name}"');
          }
        }

        if (expectedQuantity != null) {
          expectedQuantityChecks++;
          if (result.entities.quantity == expectedQuantity) {
            passedQuantities++;
          } else {
            failures.add('[$i] "$text" -> Expected qty $expectedQuantity, got ${result.entities.quantity}');
          }
        }
      }

      final accuracy = (passedIntents / totalUtterances) * 100;
      // ignore: avoid_print
      print('=== Utterance Evaluation Report ===');
      // ignore: avoid_print
      print('Total Utterances: $totalUtterances');
      // ignore: avoid_print
      print('Intent Accuracy: ${accuracy.toStringAsFixed(1)}% ($passedIntents/$totalUtterances)');
      if (expectedProductChecks > 0) {
        // ignore: avoid_print
        print('Product Match Accuracy: ${((passedProducts / expectedProductChecks) * 100).toStringAsFixed(1)}% ($passedProducts/$expectedProductChecks)');
      }
      if (expectedQuantityChecks > 0) {
        // ignore: avoid_print
        print('Quantity Accuracy: ${((passedQuantities / expectedQuantityChecks) * 100).toStringAsFixed(1)}% ($passedQuantities/$expectedQuantityChecks)');
      }

      if (failures.isNotEmpty) {
        // ignore: avoid_print
        print('--- Failures (${failures.length}) ---');
        for (final f in failures) {
          // ignore: avoid_print
          print(f);
        }
      }

      expect(accuracy, greaterThanOrEqualTo(95.0),
          reason: 'Intent classification accuracy must be at least 95% across the fixture');
    });
  });

  group('IntentParser Edge Cases', () {
    test('handles empty or whitespace-only transcript', () {
      final res = parser.parse('   ');
      expect(res.intent, equals(AssistantIntent.unknown));
      expect(res.confidence, equals(0.0));
      expect(res.confidenceLevel, equals(ConfidenceLevel.low));
    });

    test('detects ambiguous product matches', () {
      final productsWithTea = [
        ...testProducts,
        const Product(
          id: 99,
          name: 'Tata Tea Gold',
          aliases: 'tea,tea powder,chai,tata tea',
          unit: 'packet',
          sellingPrice: 130.0,
          costPrice: 110.0,
          stock: 20.0,
          safetyStock: 10.0,
          supplierDeliveryDays: 2,
          category: 'Beverages',
        ),
      ];

      final customParser = IntentParser(productsWithTea);
      final res = customParser.parse('tea stock evlo');
      expect(res.intent, equals(AssistantIntent.productStock));
      expect(res.entities.productAmbiguity, isTrue);
      expect(res.entities.product, isNull);
      expect(res.entities.productCandidates.length, greaterThanOrEqualTo(2));
    });

    test('populates alternative intents in descending order', () {
      final res = parser.parse('today sales');
      expect(res.intent, equals(AssistantIntent.todaySales));
      expect(res.confidenceLevel, equals(ConfidenceLevel.high));
      expect(res.alternativeIntents, isNotEmpty);
      if (res.alternativeIntents.length >= 2) {
        expect(res.alternativeIntents[0].score, greaterThanOrEqualTo(res.alternativeIntents[1].score));
      }
    });
  });
}
