import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/app_constants.dart';
import 'core/l10n/app_language.dart';
import 'core/l10n/ui_strings.dart';
import 'core/theme/theme.dart';
import 'data/database/app_database.dart';
import 'data/database/database_seeder.dart';
import 'data/repositories/providers.dart';
import 'presentation/splash/splash_screen.dart';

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

class StockMindApp extends ConsumerWidget {
  const StockMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider);
    final activeLocale = appLanguage == AppLanguage.tamil
        ? const Locale('ta')
        : const Locale('en');

    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      locale: activeLocale,
      supportedLocales: const [
        Locale('en'),
        Locale('ta'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        return AppLocalizationScope(
          language: appLanguage,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const SplashScreen(),
    );
  }
}
