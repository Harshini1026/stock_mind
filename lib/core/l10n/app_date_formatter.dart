import 'package:intl/intl.dart';
import 'app_language.dart';

class AppDateFormatter {
  static const List<String> _taWeekdays = [
    '',
    'திங்கள்',
    'செவ்வாய்',
    'புதன்',
    'வியாழன்',
    'வெள்ளி',
    'சனி',
    'ஞாயிறு',
  ];

  static const List<String> _taMonths = [
    '',
    'ஜனவரி',
    'பிப்ரவரி',
    'மார்ச்',
    'ஏப்ரல்',
    'மே',
    'ஜூன்',
    'ஜூலை',
    'ஆகஸ்ட்',
    'செப்டம்பர்',
    'அக்டோபர்',
    'நவம்பர்',
    'டிசம்பர்',
  ];

  static const List<String> _taMonthsShort = [
    '',
    'ஜன',
    'பிப்',
    'மார்',
    'ஏப்',
    'மே',
    'ஜூன்',
    'ஜூலை',
    'ஆக',
    'செப்',
    'அக்',
    'நவ',
    'டிச',
  ];

  /// Formats date for display in the app header (e.g. "Sunday, 29 November 2026").
  static String formatHeaderDate(DateTime date, {AppLanguage language = AppLanguage.tanglish}) {
    if (language == AppLanguage.tamil) {
      final weekday = _taWeekdays[date.weekday];
      final month = _taMonths[date.month];
      return '$weekday, ${date.day} $month ${date.year}';
    }
    // English & Tanglish both use English names with Western digits
    return DateFormat('EEEE, d MMMM yyyy').format(date);
  }

  /// Formats medium date (e.g. "29 Nov 2026").
  static String formatMediumDate(DateTime date, {AppLanguage language = AppLanguage.tanglish}) {
    if (language == AppLanguage.tamil) {
      final month = _taMonthsShort[date.month];
      return '${date.day} $month ${date.year}';
    }
    return DateFormat('d MMM yyyy').format(date);
  }

  /// Convenience alias for formatMediumDate
  static String formatDate(DateTime date, {AppLanguage language = AppLanguage.tanglish}) {
    return formatMediumDate(date, language: language);
  }

  /// Formats month and year (e.g. "November 2026").
  static String formatMonthYear(DateTime date, {AppLanguage language = AppLanguage.tanglish}) {
    if (language == AppLanguage.tamil) {
      final month = _taMonths[date.month];
      return '$month ${date.year}';
    }
    return DateFormat('MMMM yyyy').format(date);
  }

  /// Returns localized month name.
  static String monthName(int month, AppLanguage language) {
    if (month < 1 || month > 12) return '';
    if (language == AppLanguage.tamil) {
      return _taMonths[month];
    }
    return DateFormat('MMMM').format(DateTime(2026, month, 1));
  }

  /// Returns localized weekday name (1 = Monday, 7 = Sunday).
  static String weekdayName(int weekday, AppLanguage language) {
    if (weekday < 1 || weekday > 7) return '';
    if (language == AppLanguage.tamil) {
      return _taWeekdays[weekday];
    }
    const enDays = [
      '',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return enDays[weekday];
  }
}
