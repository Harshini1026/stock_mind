import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_language.dart';

const String kShopNamePrefsKey = 'shop_name_v1';
const String kOwnerNamePrefsKey = 'owner_name_v1';
const String kShopPhonePrefsKey = 'shop_phone_v1';
const String kShopAddressPrefsKey = 'shop_address_v1';
const String kShopTypePrefsKey = 'shop_type_v1';

class ShopProfile {
  final String? customShopName;
  final String? customOwnerName;
  final String? phone;
  final String? address;
  final String? shopType;

  const ShopProfile({
    this.customShopName,
    this.customOwnerName,
    this.phone,
    this.address,
    this.shopType,
  });

  String get initials {
    final name = (customOwnerName != null && customOwnerName!.trim().isNotEmpty)
        ? customOwnerName!.trim()
        : ((customShopName != null && customShopName!.trim().isNotEmpty)
            ? customShopName!.trim()
            : 'StockMind');
    final parts =
        name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'SM';
    if (parts.length == 1) {
      final s = parts[0];
      return s.length >= 2 ? s.substring(0, 2).toUpperCase() : s.toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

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
    return language == AppLanguage.tamil
        ? 'StockMind அங்காடி'
        : 'StockMind Store';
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
    String? phone,
    String? address,
    String? shopType,
  }) {
    return ShopProfile(
      customShopName: shopName ?? customShopName,
      customOwnerName: ownerName ?? customOwnerName,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      shopType: shopType ?? this.shopType,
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
      final p = _overridePrefs.getString(kShopPhonePrefsKey);
      final a = _overridePrefs.getString(kShopAddressPrefsKey);
      final t = _overridePrefs.getString(kShopTypePrefsKey);
      return ShopProfile(
        customShopName: s,
        customOwnerName: o,
        phone: p,
        address: a,
        shopType: t,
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
      final p = prefs.getString(kShopPhonePrefsKey);
      final a = prefs.getString(kShopAddressPrefsKey);
      final t = prefs.getString(kShopTypePrefsKey);
      state = ShopProfile(
        customShopName: (s != null && s.trim().isNotEmpty) ? s.trim() : null,
        customOwnerName: (o != null && o.trim().isNotEmpty) ? o.trim() : null,
        phone: (p != null && p.trim().isNotEmpty) ? p.trim() : null,
        address: (a != null && a.trim().isNotEmpty) ? a.trim() : null,
        shopType: (t != null && t.trim().isNotEmpty) ? t.trim() : null,
      );
    } catch (_) {}
  }

  Future<void> updateProfile({
    String? shopName,
    String? ownerName,
    String? phone,
    String? address,
    String? shopType,
  }) async {
    final updated = state.copyWith(
      shopName: (shopName != null && shopName.trim().isNotEmpty)
          ? shopName.trim()
          : state.customShopName,
      ownerName: (ownerName != null && ownerName.trim().isNotEmpty)
          ? ownerName.trim()
          : state.customOwnerName,
      phone: (phone != null && phone.trim().isNotEmpty)
          ? phone.trim()
          : state.phone,
      address: (address != null && address.trim().isNotEmpty)
          ? address.trim()
          : state.address,
      shopType: (shopType != null && shopType.trim().isNotEmpty)
          ? shopType.trim()
          : state.shopType,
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
      if (updated.phone != null) {
        await prefs.setString(kShopPhonePrefsKey, updated.phone!);
      }
      if (updated.address != null) {
        await prefs.setString(kShopAddressPrefsKey, updated.address!);
      }
      if (updated.shopType != null) {
        await prefs.setString(kShopTypePrefsKey, updated.shopType!);
      }
    } catch (_) {}
  }
}

final shopProfileProvider =
    NotifierProvider<ShopProfileNotifier, ShopProfile>(ShopProfileNotifier.new);
