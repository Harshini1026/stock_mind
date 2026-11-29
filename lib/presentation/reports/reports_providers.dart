import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../domain/assistant/engine/tts_text_helper.dart';
import '../../domain/models/analytics_models.dart';
import '../../domain/services/domain_providers.dart';
import '../../domain/services/metrics_service.dart';
import '../../domain/voice/speech_services.dart';
import '../../domain/voice/voice_models.dart';
import '../../domain/voice/voice_providers.dart';

/// Selection between Daily and Monthly views
enum ReportPeriodType { daily, monthly }

/// For Daily view: Today vs Yesterday
enum DailyPeriodSelection { today, yesterday }

class ReportPeriodTypeNotifier extends Notifier<ReportPeriodType> {
  @override
  ReportPeriodType build() => ReportPeriodType.daily;

  void select(ReportPeriodType type) => state = type;
}

final reportPeriodTypeProvider =
    NotifierProvider<ReportPeriodTypeNotifier, ReportPeriodType>(
      ReportPeriodTypeNotifier.new,
    );

class DailyPeriodSelectionNotifier extends Notifier<DailyPeriodSelection> {
  @override
  DailyPeriodSelection build() => DailyPeriodSelection.today;

  void select(DailyPeriodSelection selection) => state = selection;
}

final dailyPeriodSelectionProvider =
    NotifierProvider<DailyPeriodSelectionNotifier, DailyPeriodSelection>(
      DailyPeriodSelectionNotifier.new,
    );

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void setMonth(DateTime month) {
    state = DateTime(month.year, month.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

/// Computed target date for Daily view
final selectedDailyDateProvider = Provider<DateTime>((ref) {
  final selection = ref.watch(dailyPeriodSelectionProvider);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return selection == DailyPeriodSelection.today
      ? today
      : today.subtract(const Duration(days: 1));
});

/// Reactive daily report provider combining sales, products, expenses, and items
final dailyReportProvider = Provider<AsyncValue<DailyReportResult>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);
  final expensesAsync = ref.watch(allExpensesStreamProvider);
  final targetDate = ref.watch(selectedDailyDateProvider);
  final analytics = ref.watch(analyticsServiceProvider);

  if (productsAsync.isLoading ||
      salesAsync.isLoading ||
      saleItemsAsync.isLoading ||
      expensesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (productsAsync.hasError)
    return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError)
    return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError)
    return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);
  if (expensesAsync.hasError)
    return AsyncValue.error(expensesAsync.error!, expensesAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final expenses = expensesAsync.value ?? [];
  final now = DateTime.now();

  final report = analytics.dailyReport(
    products,
    saleItems,
    sales,
    expenses,
    now,
    date: targetDate,
  );

  return AsyncValue.data(report);
});

/// Reactive monthly report provider combining sales, products, expenses, and items
final monthlyReportProvider = Provider<AsyncValue<MonthlyReportResult>>((ref) {
  final productsAsync = ref.watch(allProductsStreamProvider);
  final salesAsync = ref.watch(allSalesStreamProvider);
  final saleItemsAsync = ref.watch(allSaleItemsStreamProvider);
  final expensesAsync = ref.watch(allExpensesStreamProvider);
  final selectedMonth = ref.watch(selectedMonthProvider);
  final analytics = ref.watch(analyticsServiceProvider);

  if (productsAsync.isLoading ||
      salesAsync.isLoading ||
      saleItemsAsync.isLoading ||
      expensesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (productsAsync.hasError)
    return AsyncValue.error(productsAsync.error!, productsAsync.stackTrace!);
  if (salesAsync.hasError)
    return AsyncValue.error(salesAsync.error!, salesAsync.stackTrace!);
  if (saleItemsAsync.hasError)
    return AsyncValue.error(saleItemsAsync.error!, saleItemsAsync.stackTrace!);
  if (expensesAsync.hasError)
    return AsyncValue.error(expensesAsync.error!, expensesAsync.stackTrace!);

  final products = productsAsync.value ?? [];
  final sales = salesAsync.value ?? [];
  final saleItems = saleItemsAsync.value ?? [];
  final expenses = expensesAsync.value ?? [];

  final report = analytics.monthlyReport(
    products,
    saleItems,
    sales,
    expenses,
    year: selectedMonth.year,
    month: selectedMonth.month,
  );

  return AsyncValue.data(report);
});

/// Reactive filtered expenses for the selected period
final filteredExpensesProvider = Provider<AsyncValue<List<Expense>>>((ref) {
  final expensesAsync = ref.watch(allExpensesStreamProvider);
  final periodType = ref.watch(reportPeriodTypeProvider);

  return expensesAsync.whenData((expenses) {
    if (periodType == ReportPeriodType.daily) {
      final targetDate = ref.watch(selectedDailyDateProvider);
      final dayStart = DateTime(
        targetDate.year,
        targetDate.month,
        targetDate.day,
      );
      final dayEnd = dayStart.add(const Duration(days: 1));

      final filtered = expenses
          .where((e) => !e.date.isBefore(dayStart) && e.date.isBefore(dayEnd))
          .toList();
      filtered.sort((a, b) => b.date.compareTo(a.date));
      return filtered;
    } else {
      final selectedMonth = ref.watch(selectedMonthProvider);
      final monthStart = DateTime(selectedMonth.year, selectedMonth.month, 1);
      final monthEnd = DateTime(selectedMonth.year, selectedMonth.month + 1, 1);

      final filtered = expenses
          .where(
            (e) => !e.date.isBefore(monthStart) && e.date.isBefore(monthEnd),
          )
          .toList();
      filtered.sort((a, b) => b.date.compareTo(a.date));
      return filtered;
    }
  });
});

/// State for Reports TTS narration
class ReportsVoiceState {
  final String? activeReportId;
  final bool isSpeaking;
  final bool isMuted;

  const ReportsVoiceState({
    this.activeReportId,
    this.isSpeaking = false,
    this.isMuted = false,
  });

  ReportsVoiceState copyWith({
    String? activeReportId,
    bool clearActiveReport = false,
    bool? isSpeaking,
    bool? isMuted,
  }) {
    return ReportsVoiceState(
      activeReportId: clearActiveReport
          ? null
          : (activeReportId ?? this.activeReportId),
      isSpeaking: isSpeaking ?? this.isSpeaking,
      isMuted: isMuted ?? this.isMuted,
    );
  }
}

class ReportsVoiceNotifier extends Notifier<ReportsVoiceState> {
  late SpeechOutputService _speechOutput;
  StreamSubscription<bool>? _sub;
  bool _isDisposed = false;

  @override
  ReportsVoiceState build() {
    _speechOutput = ref.read(speechOutputServiceProvider);
    final isMuted = ref.watch(
      assistantNotifierProvider.select((s) => s.isMuted),
    );

    _sub?.cancel();
    _sub = _speechOutput.isSpeakingStream.listen((speaking) {
      if (_isDisposed) return;
      if (!speaking && state.isSpeaking) {
        state = state.copyWith(isSpeaking: false, clearActiveReport: true);
      }
    });

    ref.onDispose(() {
      _isDisposed = true;
      _sub?.cancel();
    });

    return ReportsVoiceState(isMuted: isMuted);
  }

  Future<void> speakReport(String reportId, dynamic text) async {
    if (state.isSpeaking && state.activeReportId == reportId) {
      await stop();
      return;
    }

    await _speechOutput.stop();

    final isMuted = ref.read(
      assistantNotifierProvider.select((s) => s.isMuted),
    );
    if (isMuted) {
      state = state.copyWith(isMuted: true);
      return;
    }

    final assistantState = ref.read(assistantNotifierProvider);
    final lang = assistantState.currentLanguage;
    final hasTamilVoice = assistantState.hasTamilVoice;

    String rawText;
    if (text is LocalizedText) {
      rawText = text.forSpeech(lang, hasTamilVoice: hasTamilVoice);
    } else {
      rawText = text.toString();
    }

    final speechText = TtsTextHelper.formatForSpeech(rawText, lang);
    if (speechText.isEmpty) return;

    state = state.copyWith(
      activeReportId: reportId,
      isSpeaking: true,
      isMuted: false,
    );

    final isTamil =
        (lang == AppLanguage.tamil && hasTamilVoice) ||
        (lang == AppLanguage.tanglish && hasTamilVoice);
    final targetLocale = isTamil ? 'ta-IN' : 'en-IN';
    final rate = isTamil ? 0.48 : 0.50;

    await _speechOutput.speak(
      speechText,
      languageCode: targetLocale,
      speechRate: rate,
    );
  }

  Future<void> stop() async {
    await _speechOutput.stop();
    state = state.copyWith(isSpeaking: false, clearActiveReport: true);
  }
}

final reportsVoiceNotifierProvider =
    NotifierProvider<ReportsVoiceNotifier, ReportsVoiceState>(
      ReportsVoiceNotifier.new,
    );
