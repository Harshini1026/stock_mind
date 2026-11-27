import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_constants.dart';
import 'core/theme/theme.dart';
import 'data/database/app_database.dart';
import 'data/database/database_seeder.dart';
import 'data/repositories/providers.dart';
import 'presentation/shell/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Create database instance and ensure deterministic first-launch seed is applied
  final db = AppDatabase();
  final seeder = DatabaseSeeder(db);
  await seeder.seedIfEmpty();

  runApp(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
      child: const StockMindApp(),
    ),
  );
}

class StockMindApp extends StatelessWidget {
  const StockMindApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AppShell(),
    );
  }
}
