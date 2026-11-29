import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_language.dart';

const String kShopNamePrefsKey = 'shop_name_v1';
const String kOwnerNamePrefsKey = 'owner_name_v1';

class ShopProfile {
  final String? customShopName;
  final String? customOwnerName;

  const ShopProfile({
    this.customShopName,
    this.customOwnerName,
  });

  String get shopName =>
      (customShopName != null && customShopName!.trim().isNotEmpty)
          ? customShopName!
          : 'StockMind Store';

  String get ownerName =>
      (customOwnerName != null && customOwnerName!.trim().isNotEmpty)
          ? customOwnerName!
          : 'Store Owner';

  String getShopName(AppLanguage language) {
    if (customShopName != null && customShopName!.trim().isNotEmpty) {
      return customShopName!;
    }
    return language == AppLanguage.tamil ? 'StockMind அங்காடி' : 'StockMind Store';
  }

  String getOwnerName(AppLanguage language) {
    if (customOwnerName != null && customOwnerName!.trim().isNotEmpty) {
      return customOwnerName!;
    }
    return language == AppLanguage.tamil ? 'கடை உரிமையாளர்' : 'Store Owner';
  }

  ShopProfile copyWith({
    String? shopName,
    String? ownerName,
  }) {
    return ShopProfile(
      customShopName: shopName ?? customShopName,
      customOwnerName: ownerName ?? customOwnerName,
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
        customShopName: s,
        customOwnerName: o,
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
        customShopName: (s != null && s.trim().isNotEmpty) ? s.trim() : null,
        customOwnerName: (o != null && o.trim().isNotEmpty) ? o.trim() : null,
      );
    } catch (_) {}
  }

  Future<void> updateProfile({String? shopName, String? ownerName}) async {
    final updated = state.copyWith(
      shopName: (shopName != null && shopName.trim().isNotEmpty) ? shopName.trim() : state.customShopName,
      ownerName: (ownerName != null && ownerName.trim().isNotEmpty) ? ownerName.trim() : state.customOwnerName,
    );
    state = updated;
    try {
      final prefs = _overridePrefs ?? await SharedPreferences.getInstance();
      if (updated.customShopName != null) {
        await prefs.setString(kShopNamePrefsKey, updated.customShopName!);
      }
      if (updated.customOwnerName != null) {
        await prefs.setString(kOwnerNamePrefsKey, updated.customOwnerName!);
      }
    } catch (_) {}
  }
}

final shopProfileProvider =
    NotifierProvider<ShopProfileNotifier, ShopProfile>(ShopProfileNotifier.new);
