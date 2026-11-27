import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/app_constants.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/providers.dart';
import 'package:stock_mind/main.dart';

void main() {
  testWidgets('StockMind app shell launches with 5 tabs and shows live database counts', (WidgetTester tester) async {
    print('TEST: start seeding');
    final db = AppDatabase(NativeDatabase.memory());
    final seeder = DatabaseSeeder(db);
    await seeder.seedDeterministic();
    print('TEST: seeding finished');

    print('TEST: pumping widget');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const StockMindApp(),
      ),
    );
    print('TEST: initial pumpWidget done');

    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    print('TEST: 10 pumps done');

    // Verify app title
    print('TEST: checking app title');
    expect(find.text(appName), findsAtLeastNWidgets(1));

    // Verify 5 NavigationBar tabs exist
    print('TEST: checking tabs');
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('AI Assistant'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Reports & Orders'), findsOneWidget);

    // Verify live count of products (15 Items)
    print('TEST: checking 15 Items');
    expect(find.text('15 Items'), findsOneWidget);
    print('TEST: 15 Items found');

    // Tap on Inventory tab via unique bottom nav icon
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('White Refined Sugar'), findsOneWidget);

    // Tap on AI Assistant tab via bottom nav icon
    await tester.tap(find.byIcon(Icons.mic_none_outlined));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('AI Assistant'), findsAtLeastNWidgets(1));

    // Tap on Insights tab via bottom nav icon
    await tester.tap(find.byIcon(Icons.auto_graph_outlined));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Business Insights'), findsOneWidget);

    // Tap on Reports & Orders tab via bottom nav icon
    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Reports & Orders'), findsAtLeastNWidgets(1));

    // Tap on Home tab via bottom nav icon
    await tester.tap(find.byIcon(Icons.home_outlined));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Verify floating mic button exists and tapping switches to AI Assistant
    expect(find.text('Ask StockMind'), findsOneWidget);
    await tester.tap(find.text('Ask StockMind'));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('AI Assistant'), findsAtLeastNWidgets(1));

    // Unmount widget tree to cancel all active Drift stream listeners
    await tester.pumpWidget(const SizedBox());
    await db.close();
  });
}
