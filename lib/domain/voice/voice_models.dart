export '../../core/l10n/app_language.dart';
import '../../core/l10n/app_language.dart';

typedef VoiceLanguage = AppLanguage;

/// Represents a bilingual string variant across English and Tamil script.
class LocalizedText {
  final String en;
  final String ta;

  const LocalizedText({
    required this.en,
    required this.ta,
  });

  /// Returns the text to display in the UI for the given language.
  String forLanguage(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.english:
        return en;
      case AppLanguage.tamil:
        return ta;
    }
  }

  /// Returns the text to be spoken via TTS.
  String forSpeech(AppLanguage lang, {bool hasTamilVoice = true}) {
    switch (lang) {
      case AppLanguage.english:
        return en;
      case AppLanguage.tamil:
        return ta;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalizedText &&
          runtimeType == other.runtimeType &&
          en == other.en &&
          ta == other.ta;

  @override
  int get hashCode => en.hashCode ^ ta.hashCode;

  @override
  String toString() => 'LocalizedText(en: $en, ta: $ta)';
}

enum MessageRole {
  user,
  assistant,
}

enum ReplyKind {
  info,
  confirmation,
  success,
  clarification,
  error,
}

class AssistantActionButton {
  final String label;
  final String actionText;
  final bool isPrimary;
  final bool isDestructive;

  const AssistantActionButton({
    required this.label,
    required this.actionText,
    this.isPrimary = false,
    this.isDestructive = false,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssistantActionButton &&
          runtimeType == other.runtimeType &&
          label == other.label &&
          actionText == other.actionText &&
          isPrimary == other.isPrimary &&
          isDestructive == other.isDestructive;

  @override
  int get hashCode =>
      label.hashCode ^
      actionText.hashCode ^
      isPrimary.hashCode ^
      isDestructive.hashCode;
}

class ChatMessage {
  final String id;
  final MessageRole role;
  final String text;
  final DateTime createdAt;
  final ReplyKind? kind;
  final List<AssistantActionButton> actionButtons;
  final dynamic parseTrace; // ParseResult or GeminiTrace
  final bool isAiGenerated;
  final String? aiBadgeText;
  final LocalizedText? localizedText;
  final AppLanguage? language;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.kind,
    this.actionButtons = const [],
    this.parseTrace,
    this.isAiGenerated = false,
    this.aiBadgeText,
    this.localizedText,
    this.language,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChatMessage &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          role == other.role &&
          text == other.text;

  @override
  int get hashCode => id.hashCode ^ role.hashCode ^ text.hashCode;
}

class NavigationEvent {
  final String target;
  final dynamic args;

  const NavigationEvent({required this.target, this.args});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NavigationEvent &&
          runtimeType == other.runtimeType &&
          target == other.target;

  @override
  int get hashCode => target.hashCode;
}

class AssistantReply {
  final String text;
  final String spokenText;
  final LocalizedText? localizedText;
  final List<String> suggestedChips;
  final ReplyKind kind;
  final List<AssistantActionButton> actionButtons;
  final dynamic parseTrace;
  final bool isAiGenerated;
  final String? aiBadgeText;
  final NavigationEvent? navigationEvent;

  AssistantReply({
    required this.text,
    String? spokenText,
    this.localizedText,
    this.suggestedChips = const [],
    this.kind = ReplyKind.info,
    this.actionButtons = const [],
    this.parseTrace,
    this.isAiGenerated = false,
    this.aiBadgeText,
    this.navigationEvent,
  }) : spokenText = spokenText ?? text;

  AssistantReply copyWith({
    String? text,
    String? spokenText,
    LocalizedText? localizedText,
    List<String>? suggestedChips,
    ReplyKind? kind,
    List<AssistantActionButton>? actionButtons,
    dynamic parseTrace,
    bool? isAiGenerated,
    String? aiBadgeText,
    NavigationEvent? navigationEvent,
  }) {
    return AssistantReply(
      text: text ?? this.text,
      spokenText: spokenText ?? this.spokenText,
      localizedText: localizedText ?? this.localizedText,
      suggestedChips: suggestedChips ?? this.suggestedChips,
      kind: kind ?? this.kind,
      actionButtons: actionButtons ?? this.actionButtons,
      parseTrace: parseTrace ?? this.parseTrace,
      isAiGenerated: isAiGenerated ?? this.isAiGenerated,
      aiBadgeText: aiBadgeText ?? this.aiBadgeText,
      navigationEvent: navigationEvent ?? this.navigationEvent,
    );
  }
}

enum AssistantStatus {
  idle,
  listening,
  processing,
  speaking,
  error,
}

enum AssistantErrorReason {
  permissionDenied,
  permissionPermanentlyDenied,
  recognizerUnavailable,
  noSpeech,
  networkError,
  other,
}

class AssistantState {
  final AssistantStatus status;
  final AssistantErrorReason? errorReason;
  final String? errorMessage;
  final String currentPartialTranscript;
  final List<ChatMessage> messages;
  final bool isMuted;
  final AppLanguage currentLanguage;
  final String outputLanguageCode; // 'en-IN' or 'ta-IN'
  final String? localeWarning;
  final String? ttsWarning;
  final List<String> suggestedChips;
  final bool autoListenAfterQuestions;
  final String? lastSpokenReply;
  final NavigationEvent? pendingNavigation;
  final bool hasTamilVoice;
  final String? tamilVoiceBanner;

  const AssistantState({
    this.status = AssistantStatus.idle,
    this.errorReason,
    this.errorMessage,
    this.currentPartialTranscript = '',
    this.messages = const [],
    this.isMuted = false,
    this.currentLanguage = AppLanguage.english,
    this.outputLanguageCode = 'en-IN',
    this.localeWarning,
    this.ttsWarning,
    this.suggestedChips = const [
      'Add stock',
      'Create a bill',
      "Ask today's sales",
      'Low stock',
      'What to order',
      'Create the draft',
    ],
    this.autoListenAfterQuestions = true,
    this.lastSpokenReply,
    this.pendingNavigation,
    this.hasTamilVoice = true,
    this.tamilVoiceBanner,
  });

  AssistantState copyWith({
    AssistantStatus? status,
    AssistantErrorReason? errorReason,
    bool clearError = false,
    String? errorMessage,
    String? currentPartialTranscript,
    List<ChatMessage>? messages,
    bool? isMuted,
    AppLanguage? currentLanguage,
    String? outputLanguageCode,
    String? localeWarning,
    bool clearLocaleWarning = false,
    String? ttsWarning,
    bool clearTtsWarning = false,
    List<String>? suggestedChips,
    bool? autoListenAfterQuestions,
    String? lastSpokenReply,
    NavigationEvent? pendingNavigation,
    bool clearPendingNavigation = false,
    bool? hasTamilVoice,
    String? tamilVoiceBanner,
    bool clearTamilVoiceBanner = false,
  }) {
    return AssistantState(
      status: status ?? this.status,
      errorReason: clearError ? null : (errorReason ?? this.errorReason),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      currentPartialTranscript:
          currentPartialTranscript ?? this.currentPartialTranscript,
      messages: messages ?? this.messages,
      isMuted: isMuted ?? this.isMuted,
      currentLanguage: currentLanguage ?? this.currentLanguage,
      outputLanguageCode: outputLanguageCode ?? this.outputLanguageCode,
      localeWarning:
          clearLocaleWarning ? null : (localeWarning ?? this.localeWarning),
      ttsWarning: clearTtsWarning ? null : (ttsWarning ?? this.ttsWarning),
      suggestedChips: suggestedChips ?? this.suggestedChips,
      autoListenAfterQuestions:
          autoListenAfterQuestions ?? this.autoListenAfterQuestions,
      lastSpokenReply: lastSpokenReply ?? this.lastSpokenReply,
      pendingNavigation: clearPendingNavigation
          ? null
          : (pendingNavigation ?? this.pendingNavigation),
      hasTamilVoice: hasTamilVoice ?? this.hasTamilVoice,
      tamilVoiceBanner: clearTamilVoiceBanner
          ? null
          : (tamilVoiceBanner ?? this.tamilVoiceBanner),
    );
  }
}
