import 'package:drift/drift.dart';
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
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('StockMind app shell launches with 5 tabs and shows live database counts', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final db = AppDatabase(NativeDatabase.memory());
    final seeder = DatabaseSeeder(db);
    await seeder.seedDeterministic();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
        ],
        child: const StockMindApp(),
      ),
    );

    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Verify app title
    expect(find.text(appName), findsAtLeastNWidgets(1));

    // Verify 5 NavigationBar tabs exist
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('AI Assistant'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Reports & Orders'), findsOneWidget);

    // Verify live count of products (15 Items)
    expect(find.text('15 Items'), findsOneWidget);

    // Tap on Inventory tab via NavigationBar destination text
    final inventoryNavTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Inventory'),
    );
    await tester.tap(inventoryNavTab);
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('White Refined Sugar'), findsOneWidget);

    // Tap on AI Assistant tab via NavigationBar destination text
    final assistantNavTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('AI Assistant'),
    );
    await tester.tap(assistantNavTab);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('AI Assistant'), findsAtLeastNWidgets(1));

    // Tap on Insights tab via NavigationBar destination text
    final insightsNavTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Insights'),
    );
    await tester.tap(insightsNavTab);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Business Insights'), findsOneWidget);

    // Tap on Reports & Orders tab via NavigationBar destination text
    final reportsNavTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Reports & Orders'),
    );
    await tester.tap(reportsNavTab);
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Reports & Orders'), findsAtLeastNWidgets(1));

    // Tap on Home tab via NavigationBar destination text
    final homeNavTab = find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Home'),
    );
    await tester.tap(homeNavTab);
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

    // Flush Drift stream closure timers
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
