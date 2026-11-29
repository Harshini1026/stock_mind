import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kShopNamePrefsKey = 'shop_name_v1';
const String kOwnerNamePrefsKey = 'owner_name_v1';

class ShopProfile {
  final String shopName;
  final String ownerName;

  const ShopProfile({
    this.shopName = 'StockMind Store',
    this.ownerName = 'Store Owner',
  });

  ShopProfile copyWith({
    String? shopName,
    String? ownerName,
  }) {
    return ShopProfile(
      shopName: shopName ?? this.shopName,
      ownerName: ownerName ?? this.ownerName,
    );
  }
}

class ShopProfileNotifier extends Notifier<ShopProfile> {
  final SharedPreferences? _overridePrefs;

  ShopProfileNotifier([this._overridePrefs]);

  @override
  ShopProfile build() {
    if (_overridePrefs != null) {
      final s = _overridePrefs.getString(kShopNamePrefsKey);
      final o = _overridePrefs.getString(kOwnerNamePrefsKey);
      return ShopProfile(
        shopName: s ?? 'StockMind Store',
        ownerName: o ?? 'Store Owner',
      );
    }
    _load();
    return const ShopProfile();
  }

  Future<void> _load() async {
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      final s = prefs.getString(kShopNamePrefsKey);
      final o = prefs.getString(kOwnerNamePrefsKey);
      state = ShopProfile(
        shopName: (s != null && s.trim().isNotEmpty) ? s.trim() : 'StockMind Store',
        ownerName: (o != null && o.trim().isNotEmpty) ? o.trim() : 'Store Owner',
      );
    } catch (_) {}
  }

  Future<void> updateProfile({String? shopName, String? ownerName}) async {
    final updated = state.copyWith(
      shopName: (shopName != null && shopName.trim().isNotEmpty) ? shopName.trim() : state.shopName,
      ownerName: (ownerName != null && ownerName.trim().isNotEmpty) ? ownerName.trim() : state.ownerName,
    );
    state = updated;
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      await prefs.setString(kShopNamePrefsKey, updated.shopName);
      await prefs.setString(kOwnerNamePrefsKey, updated.ownerName);
    } catch (_) {}
  }
}

final shopProfileProvider =
    NotifierProvider<ShopProfileNotifier, ShopProfile>(ShopProfileNotifier.new);
