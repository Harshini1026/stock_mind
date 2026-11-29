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
      expect(AppLanguage.values.length, equals(2));
      expect(AppLanguage.english.displayName, equals('English'));
      expect(AppLanguage.tamil.displayName, equals('தமிழ்'));

      expect(AppLanguage.english.inputLocaleId, equals('en-IN'));
      expect(AppLanguage.tamil.inputLocaleId, equals('ta-IN'));

      expect(AppLanguage.english.ttsLocaleId, equals('en-IN'));
      expect(AppLanguage.tamil.ttsLocaleId, equals('ta-IN'));
    });

    test(
      '2. Default language on first launch is strictly English under app_language_v2',
      () {
        final container = ProviderContainer(
          overrides: [
            appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
          ],
        );
        addTearDown(container.dispose);

        final current = container.read(appLanguageProvider);
        expect(current, equals(AppLanguage.english));
        expect(kAppLanguagePrefsKey, equals('app_language_v2'));
      },
    );

    test(
      '3. Changing language persists to SharedPreferences under app_language_v2',
      () async {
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

        // Switch back to English
        await notifier.setLanguage(AppLanguage.english);
        expect(
          container.read(appLanguageProvider),
          equals(AppLanguage.english),
        );
        expect(prefs.getString(kAppLanguagePrefsKey), equals('english'));
      },
    );

    test(
      '4. Language restores on app restart from persisted key app_language_v2',
      () async {
        await prefs.setString(kAppLanguagePrefsKey, 'tamil');

        final container = ProviderContainer(
          overrides: [
            appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
          ],
        );
        addTearDown(container.dispose);

        expect(container.read(appLanguageProvider), equals(AppLanguage.tamil));
      },
    );

    test(
      '5. Old app_language_v1 or tanglish is ignored and defaults to English',
      () async {
        await prefs.setString('app_language_v1', 'tanglish');

        final container = ProviderContainer(
          overrides: [
            appLanguageProvider.overrideWith(() => AppLanguageNotifier(prefs)),
          ],
        );
        addTearDown(container.dispose);

        expect(
          container.read(appLanguageProvider),
          equals(AppLanguage.english),
        );
      },
    );
  });
}
