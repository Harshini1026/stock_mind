enum VoiceLanguage {
  englishTanglish('en-IN', 'English / Tanglish', 'en'),
  tamil('ta-IN', 'தமிழ் (Tamil)', 'ta');

  final String localeId;
  final String label;
  final String ttsCode;

  const VoiceLanguage(this.localeId, this.label, this.ttsCode);
}

enum MessageRole {
  user,
  assistant,
}

class ChatMessage {
  final String id;
  final MessageRole role;
  final String text;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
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

class AssistantReply {
  final String text;
  final String spokenText;
  final List<String> suggestedChips;

  AssistantReply({
    required this.text,
    String? spokenText,
    this.suggestedChips = const [],
  }) : spokenText = spokenText ?? text;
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
  final VoiceLanguage currentLanguage;
  final String outputLanguageCode; // 'en-IN' or 'ta-IN'
  final String? localeWarning;
  final String? ttsWarning;
  final List<String> suggestedChips;
  final String? lastSpokenReply;

  const AssistantState({
    this.status = AssistantStatus.idle,
    this.errorReason,
    this.errorMessage,
    this.currentPartialTranscript = '',
    this.messages = const [],
    this.isMuted = false,
    this.currentLanguage = VoiceLanguage.englishTanglish,
    this.outputLanguageCode = 'en-IN',
    this.localeWarning,
    this.ttsWarning,
    this.suggestedChips = const [
      'Innaiku evlo sales aachu?',
      'Endha products low stock-la irukku?',
      'Enna products order pannanum?',
      '10 sugar packets sell aayiduchu',
    ],
    this.lastSpokenReply,
  });

  AssistantState copyWith({
    AssistantStatus? status,
    AssistantErrorReason? errorReason,
    bool clearError = false,
    String? errorMessage,
    String? currentPartialTranscript,
    List<ChatMessage>? messages,
    bool? isMuted,
    VoiceLanguage? currentLanguage,
    String? outputLanguageCode,
    String? localeWarning,
    bool clearLocaleWarning = false,
    String? ttsWarning,
    bool clearTtsWarning = false,
    List<String>? suggestedChips,
    String? lastSpokenReply,
  }) {
    return AssistantState(
      status: status ?? this.status,
      errorReason: clearError ? null : (errorReason ?? this.errorReason),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      currentPartialTranscript: currentPartialTranscript ?? this.currentPartialTranscript,
      messages: messages ?? this.messages,
      isMuted: isMuted ?? this.isMuted,
      currentLanguage: currentLanguage ?? this.currentLanguage,
      outputLanguageCode: outputLanguageCode ?? this.outputLanguageCode,
      localeWarning: clearLocaleWarning ? null : (localeWarning ?? this.localeWarning),
      ttsWarning: clearTtsWarning ? null : (ttsWarning ?? this.ttsWarning),
      suggestedChips: suggestedChips ?? this.suggestedChips,
      lastSpokenReply: lastSpokenReply ?? this.lastSpokenReply,
    );
  }
}
