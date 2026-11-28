import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_mind/core/l10n/app_language.dart';

void main() {
  group('AppLanguage and AppLanguageNotifier Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('1. AppLanguage properties and display names are correct', () {
      expect(AppLanguage.english.displayName, equals('English'));
      expect(AppLanguage.tamil.displayName, equals('தமிழ்'));
      expect(AppLanguage.tanglish.displayName, equals('Tanglish'));

      expect(AppLanguage.english.inputLocaleId, equals('en-IN'));
      expect(AppLanguage.tamil.inputLocaleId, equals('ta-IN'));
      expect(AppLanguage.tanglish.inputLocaleId, equals('en-IN'));

      expect(AppLanguage.english.ttsLocaleId, equals('en-IN'));
      expect(AppLanguage.tamil.ttsLocaleId, equals('ta-IN'));
      expect(AppLanguage.tanglish.ttsLocaleId, equals('ta-IN'));
    });

    test('2. Default language on first launch is strictly Tanglish', () {
      final container = ProviderContainer(
        overrides: [
          appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final current = container.read(appLanguageProvider);
      expect(current, equals(AppLanguage.tanglish));
    });

    test('3. Changing language persists to SharedPreferences under app_language_v1', () async {
      final container = ProviderContainer(
        overrides: [
          appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(appLanguageProvider.notifier);
      await notifier.setLanguage(AppLanguage.tamil);

      expect(container.read(appLanguageProvider), equals(AppLanguage.tamil));
      expect(prefs.getString(kAppLanguagePrefsKey), equals('tamil'));

      // Switch to English
      await notifier.setLanguage(AppLanguage.english);
      expect(container.read(appLanguageProvider), equals(AppLanguage.english));
      expect(prefs.getString(kAppLanguagePrefsKey), equals('english'));
    });

    test('4. Language restores on app restart from persisted key', () async {
      await prefs.setString(kAppLanguagePrefsKey, 'tamil');

      final container = ProviderContainer(
        overrides: [
          appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(appLanguageProvider), equals(AppLanguage.tamil));
    });
  });
}
