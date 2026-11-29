import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_mind/core/profile/shop_profile.dart';

void main() {
  group('ShopProfile and ShopProfileNotifier Persistence Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('1. Default profile values are StockMind Store and Store Owner', () {
      final container = ProviderContainer(
        overrides: [
          shopProfileProvider.overrideWith(() => ShopProfileNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final profile = container.read(shopProfileProvider);
      expect(profile.shopName, equals('StockMind Store'));
      expect(profile.ownerName, equals('Store Owner'));
    });

    test('2. Updating shop name persists to SharedPreferences under shop_name_v1', () async {
      final container = ProviderContainer(
        overrides: [
          shopProfileProvider.overrideWith(() => ShopProfileNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shopProfileProvider.notifier);
      await notifier.updateProfile(shopName: 'Green Grocery');

      expect(container.read(shopProfileProvider).shopName, equals('Green Grocery'));
      expect(prefs.getString(kShopNamePrefsKey), equals('Green Grocery'));
    });

    test('3. Updating owner name persists to SharedPreferences under owner_name_v1', () async {
      final container = ProviderContainer(
        overrides: [
          shopProfileProvider.overrideWith(() => ShopProfileNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shopProfileProvider.notifier);
      await notifier.updateProfile(ownerName: 'Ramesh Kumar');

      expect(container.read(shopProfileProvider).ownerName, equals('Ramesh Kumar'));
      expect(prefs.getString(kOwnerNamePrefsKey), equals('Ramesh Kumar'));
    });

    test('4. Existing saved values in SharedPreferences are loaded on initialization', () async {
      await prefs.setString(kShopNamePrefsKey, 'Super Star Mart');
      await prefs.setString(kOwnerNamePrefsKey, 'Sundar');

      final container = ProviderContainer(
        overrides: [
          shopProfileProvider.overrideWith(() => ShopProfileNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final profile = container.read(shopProfileProvider);
      expect(profile.shopName, equals('Super Star Mart'));
      expect(profile.ownerName, equals('Sundar'));
    });

    test('5. Whitespace-only or empty strings do not overwrite with empty values', () async {
      final container = ProviderContainer(
        overrides: [
          shopProfileProvider.overrideWith(() => ShopProfileNotifier(prefs)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(shopProfileProvider.notifier);
      await notifier.updateProfile(shopName: '   ', ownerName: '');

      final profile = container.read(shopProfileProvider);
      expect(profile.shopName, equals('StockMind Store'));
      expect(profile.ownerName, equals('Store Owner'));
    });
  });
}
