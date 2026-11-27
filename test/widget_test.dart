import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stock_mind/core/app_constants.dart';
import 'package:stock_mind/data/database/app_database.dart';
import 'package:stock_mind/data/database/database_seeder.dart';
import 'package:stock_mind/data/repositories/providers.dart';
import 'package:stock_mind/main.dart';

void main() {
  testWidgets('StockMind app shell launches with 5 tabs and shows live database counts', (WidgetTester tester) async {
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

    await tester.pumpAndSettle();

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

    // Tap on Inventory tab
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Inventory Management'), findsOneWidget);

    // Tap on AI Assistant tab
    await tester.tap(find.text('AI Assistant'));
    await tester.pumpAndSettle();
    expect(find.text('AI Assistant'), findsAtLeastNWidgets(1));

    // Tap on Insights tab
    await tester.tap(find.text('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('Business Insights'), findsOneWidget);

    // Tap on Reports & Orders tab
    await tester.tap(find.text('Reports & Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Reports & Orders'), findsAtLeastNWidgets(1));

    // Tap on Home tab to return home
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    // Verify floating mic button exists and tapping switches to AI Assistant
    expect(find.text('Ask StockMind'), findsOneWidget);
    await tester.tap(find.text('Ask StockMind'));
    await tester.pumpAndSettle();
    expect(find.text('AI Assistant'), findsAtLeastNWidgets(1));

    await db.close();
  });
}
