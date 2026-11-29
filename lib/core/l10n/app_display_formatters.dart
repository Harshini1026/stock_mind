import 'package:flutter/widgets.dart';
import 'app_language.dart';
import 'ui_strings.dart';

/// Formats product units for bilingual UI display without altering stored database values.
class AppUnitFormatter {
  const AppUnitFormatter._();

  static String format(String unit, AppLanguage language) {
    if (language == AppLanguage.english) {
      return unit;
    }
    final normalized = unit.trim().toLowerCase();
    switch (normalized) {
      case 'kg':
      case 'kilogram':
      case 'kgs':
        return 'கிலோ';
      case 'g':
      case 'gram':
      case 'grams':
        return 'கிராம்';
      case 'litre':
      case 'liter':
      case 'l':
      case 'litres':
      case 'liters':
        return 'லிட்டர்';
      case 'ml':
        return 'மி.லி';
      case 'packet':
      case 'packets':
      case 'pkt':
        return 'பாக்கெட்';
      case 'piece':
      case 'pieces':
      case 'pc':
      case 'pcs':
        return 'எண்ணிக்கை';
      case 'box':
      case 'boxes':
        return 'பெட்டி';
      case 'bottle':
      case 'bottles':
        return 'பாட்டில்';
      case 'can':
      case 'cans':
        return 'கேன்';
      default:
        return unit;
    }
  }
}

/// Formats inventory and expense categories for bilingual UI display.
class AppCategoryFormatter {
  const AppCategoryFormatter._();

  static String format(String category, AppLanguage language) {
    if (language == AppLanguage.english) {
      return category;
    }
    final normalized = category.trim().toLowerCase();
    switch (normalized) {
      case 'all':
        return 'அனைத்தும்';
      case 'staples':
        return 'அடிப்படை மளிகை';
      case 'oils':
        return 'எண்ணெய் வகைகள்';
      case 'pulses':
        return 'பருப்பு வகைகள்';
      case 'beverages':
        return 'பானங்கள்';
      case 'snacks':
        return 'தின்பண்டங்கள்';
      case 'dairy':
        return 'பால் பொருட்கள்';
      case 'personal care':
        return 'தனிநபர் பராமரிப்பு';
      case 'household care':
        return 'வீட்டு பராமரிப்பு';
      case 'spices':
        return 'மசாலா பொருட்கள்';
      case 'instant food':
        return 'உடனடி உணவு';
      case 'general':
        return 'பொதுவானவை';
      case 'rent':
        return 'வாடகை';
      case 'wages':
        return 'சம்பளம்';
      case 'transport':
        return 'போக்குவரத்து';
      case 'electricity':
        return 'மின்சாரம்';
      case 'other':
      case 'others':
        return 'மற்றவை';
      default:
        return category;
    }
  }
}

/// Context extensions for easy access to localized display helpers.
extension AppDisplayFormattersContext on BuildContext {
  String formatUnit(String unit) =>
      AppUnitFormatter.format(unit, appLanguage);

  String formatCategory(String category) =>
      AppCategoryFormatter.format(category, appLanguage);
}
