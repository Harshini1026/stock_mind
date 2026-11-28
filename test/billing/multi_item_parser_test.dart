import 'dart:convert';
import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/product_repository.dart';
import 'package:stock_mind/domain/assistant/nlp/multi_item_parser.dart';

void main() {
  group('MultiItemParser Fixture Evaluation', () {
    late AppDatabase db;
    late List<Product> products;
    late MultiItemParser parser;
    late List<Map<String, dynamic>> fixtures;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      final seeder = DatabaseSeeder(db);
      await seeder.seedDeterministic();

      final productRepo = ProductRepository(db);
      products = await productRepo.getAllProducts();
      parser = MultiItemParser(products);

      final file = File('test/fixtures/multi_item_utterances.json');
      final jsonStr = await file.readAsString();
      fixtures = (jsonDecode(jsonStr) as List).cast<Map<String, dynamic>>();
    });

    tearDown(() async {
      await db.close();
    });

    test('evaluates test/fixtures/multi_item_utterances.json with high accuracy', () {
      int passed = 0;
      final failures = <String>[];

      for (int i = 0; i < fixtures.length; i++) {
        final fixture = fixtures[i];
        final text = fixture['text'] as String;
        final expectedItems = (fixture['expectedItems'] as List).cast<Map<String, dynamic>>();
        final expectedUnresolved = (fixture['unresolvedCount'] as num?)?.toInt() ?? 0;

        final result = parser.parse(text);

        bool matches = true;
        final details = <String>[];

        if (result.unresolvedFragments.length != expectedUnresolved) {
          matches = false;
          details.add(
              'Unresolved count mismatch: got ${result.unresolvedFragments.length}, expected $expectedUnresolved (${result.unresolvedFragments})');
        }

        if (result.items.length != expectedItems.length) {
          matches = false;
          details.add(
              'Items count mismatch: got ${result.items.length}, expected ${expectedItems.length} (${result.items})');
        } else {
          for (int j = 0; j < expectedItems.length; j++) {
            final expected = expectedItems[j];
            final actual = result.items[j];

            if (actual.product?.name != expected['product']) {
              matches = false;
              details.add(
                  'Item #$j product: got "${actual.product?.name}", expected "${expected['product']}"');
            }

            final expQty = (expected['quantity'] as num).toDouble();
            if ((actual.quantity - expQty).abs() > 0.01) {
              matches = false;
              details.add(
                  'Item #$j quantity: got ${actual.quantity}, expected $expQty');
            }
          }
        }

        if (matches) {
          passed++;
        } else {
          failures.add('Fixture #$i ("$text") failed:\n  ${details.join("\n  ")}');
        }
      }

      final passRate = (passed / fixtures.length) * 100;
      // ignore: avoid_print
      print('\n========================================');
      // ignore: avoid_print
      print('MultiItemParser Fixture Evaluation:');
      // ignore: avoid_print
      print('Total Utterances: ${fixtures.length}');
      // ignore: avoid_print
      print('Passed: $passed / ${fixtures.length} (${passRate.toStringAsFixed(1)}%)');
      if (failures.isNotEmpty) {
        // ignore: avoid_print
        print('Failures:');
        for (final f in failures) {
          // ignore: avoid_print
          print('  - $f');
        }
      }
      // ignore: avoid_print
      print('========================================\n');

      expect(passRate, greaterThanOrEqualTo(90.0));
      expect(failures, isEmpty);
    });
  });
}
