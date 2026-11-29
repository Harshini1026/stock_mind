import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_mind/domain/voice/voice.dart';

class FakeSpeechInputService implements SpeechInputService {
  bool initialized = true;
  bool isListeningValue = false;
  List<String> locales = ['en-IN', 'ta-IN'];

  void Function(String)? onPartialCallback;
  void Function(String)? onFinalCallback;

  void Function(String)? onErrorCallback;
  String? lastLocaleId;

  @override
  bool get isListening => isListeningValue;

  @override
  Future<bool> initialize() async => initialized;

  @override
  Future<List<String>> availableLocales() async => locales;

  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String text) onPartial,
    required void Function(String text) onFinal,
    required void Function(String error) onError,
    Duration? pauseFor,
  }) async {
    lastLocaleId = localeId;
    isListeningValue = true;
    onPartialCallback = onPartial;
    onFinalCallback = onFinal;
    onErrorCallback = onError;
  }

  @override
  Future<void> stop() async {
    isListeningValue = false;
  }

  @override
  Future<void> cancel() async {
    isListeningValue = false;
  }
}

class FakeSpeechOutputService implements SpeechOutputService {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool isSpeaking = false;
  String? lastSpokenText;
  String? lastLanguageCode;
  int speakCount = 0;
  int stopCount = 0;
  List<String> languages = ['en-IN', 'ta-IN'];

  @override
  Stream<bool> get isSpeakingStream => _controller.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<String>> availableLanguages() async => languages;

  @override
  Future<bool> isTamilVoiceAvailable() async =>
      languages.any((l) => l.toLowerCase().startsWith('ta'));

  @override
  Future<Map<String, String>> getTtsInfo() async => {
    'engine': 'Fake TTS Engine',
    'voice': 'Fake Tamil Voice',
    'hasTamil': 'Installed',
  };

  @override
  Future<void> speak(
    String text, {
    required String languageCode,
    double? speechRate,
  }) async {
    isSpeaking = true;
    lastSpokenText = text;
    lastLanguageCode = languageCode;
    speakCount++;
    _controller.add(true);
  }

  @override
  Future<void> stop() async {
    isSpeaking = false;
    stopCount++;
    _controller.add(false);
  }

  void simulateSpeechFinished() {
    isSpeaking = false;
    _controller.add(false);
  }
}

class FakeAssistantEngine implements AssistantEngine {
  String replyText = 'Test reply from assistant';
  String? lastQuery;
  VoiceLanguage? lastLanguage;
  List<String> chips = ['Chip 1', 'Chip 2'];

  @override
  Future<AssistantReply> handle(
    String text, {
    required VoiceLanguage language,
  }) async {
    lastQuery = text;
    lastLanguage = language;
    return AssistantReply(
      text: replyText,
      spokenText: replyText,
      suggestedChips: chips,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSpeechInputService fakeInput;
  late FakeSpeechOutputService fakeOutput;
  late FakeAssistantEngine fakeEngine;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    fakeInput = FakeSpeechInputService();
    fakeOutput = FakeSpeechOutputService();
    fakeEngine = FakeAssistantEngine();
  });

  ProviderContainer createContainer({
    PermissionStatus permissionStatus = PermissionStatus.granted,
  }) {
    return ProviderContainer(
      overrides: [
        speechInputServiceProvider.overrideWithValue(fakeInput),
        speechOutputServiceProvider.overrideWithValue(fakeOutput),
        assistantEngineProvider.overrideWithValue(fakeEngine),
        sharedPreferencesProvider.overrideWithValue(prefs),
        permissionRequesterProvider.overrideWithValue(
          () async => permissionStatus,
        ),
        appSettingsOpenerProvider.overrideWithValue(() async => true),
      ],
    );
  }

  group('AssistantNotifier Tests', () {
    test(
      '1. Full happy path: listening -> partial -> final -> reply -> speaking -> idle',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        final notifier = container.read(assistantNotifierProvider.notifier);
        expect(
          container.read(assistantNotifierProvider).status,
          equals(AssistantStatus.idle),
        );

        // 1. Tap mic to start listening
        await notifier.tapMic();
        expect(
          container.read(assistantNotifierProvider).status,
          equals(AssistantStatus.listening),
        );
        expect(fakeInput.isListening, isTrue);

        // 2. Stream partial words
        fakeInput.onPartialCallback?.call('Sugar stock');
        expect(
          container.read(assistantNotifierProvider).currentPartialTranscript,
          equals('Sugar stock'),
        );

        // 3. Final words recognized
        fakeInput.onFinalCallback?.call('Sugar stock evlo irukku?');
        await Future<void>.delayed(const Duration(milliseconds: 50));

        // 4. Processing -> Reply -> Speaking
        final state = container.read(assistantNotifierProvider);
        expect(fakeEngine.lastQuery, equals('Sugar stock evlo irukku?'));
        expect(state.messages.length, equals(2));
        expect(state.messages[0].role, equals(MessageRole.user));
        expect(state.messages[0].text, equals('Sugar stock evlo irukku?'));
        expect(state.messages[1].role, equals(MessageRole.assistant));
        expect(state.messages[1].text, equals('Test reply from assistant'));
        expect(state.status, equals(AssistantStatus.speaking));
        expect(fakeOutput.speakCount, equals(1));
        expect(fakeOutput.lastSpokenText, equals('Test reply from assistant'));

        // 5. Speech completes -> returns to idle
        fakeOutput.simulateSpeechFinished();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          container.read(assistantNotifierProvider).status,
          equals(AssistantStatus.idle),
        );
      },
    );

    test('2. Mute prevents speaking', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(assistantNotifierProvider.notifier);
      await notifier.toggleMute();
      expect(container.read(assistantNotifierProvider).isMuted, isTrue);

      await notifier.processUserQuery('Innaiku sales evlo?');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(fakeOutput.speakCount, equals(0));
      expect(
        container.read(assistantNotifierProvider).status,
        equals(AssistantStatus.idle),
      );
      expect(
        container.read(assistantNotifierProvider).messages.length,
        equals(2),
      );
    });

    test(
      '3. Barge-in stops speech when mic is tapped while speaking',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        final notifier = container.read(assistantNotifierProvider.notifier);

        // Trigger speech
        await notifier.processUserQuery('Hello');
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          container.read(assistantNotifierProvider).status,
          equals(AssistantStatus.speaking),
        );

        // Mic tap while speaking -> barge-in
        await notifier.tapMic();
        expect(fakeOutput.stopCount, greaterThanOrEqualTo(1));
        expect(
          container.read(assistantNotifierProvider).status,
          equals(AssistantStatus.listening),
        );
      },
    );

    test(
      '4. Permission denied and permanently denied states handled cleanly',
      () async {
        // Denied
        final deniedContainer = createContainer(
          permissionStatus: PermissionStatus.denied,
        );
        addTearDown(deniedContainer.dispose);

        final deniedNotifier = deniedContainer.read(
          assistantNotifierProvider.notifier,
        );
        await deniedNotifier.tapMic();

        final deniedState = deniedContainer.read(assistantNotifierProvider);
        expect(deniedState.status, equals(AssistantStatus.error));
        expect(
          deniedState.errorReason,
          equals(AssistantErrorReason.permissionDenied),
        );
        expect(
          deniedState.errorMessage,
          contains('Microphone permission theva'),
        );

        // Permanently denied
        final permContainer = createContainer(
          permissionStatus: PermissionStatus.permanentlyDenied,
        );
        addTearDown(permContainer.dispose);

        final permNotifier = permContainer.read(
          assistantNotifierProvider.notifier,
        );
        await permNotifier.tapMic();

        final permState = permContainer.read(assistantNotifierProvider);
        expect(permState.status, equals(AssistantStatus.error));
        expect(
          permState.errorReason,
          equals(AssistantErrorReason.permissionPermanentlyDenied),
        );
        expect(permState.errorMessage, contains('Settings-la allow pannunga'));
      },
    );

    test('5. No speech heard triggers noSpeech error', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(assistantNotifierProvider.notifier);
      await notifier.tapMic();
      expect(
        container.read(assistantNotifierProvider).status,
        equals(AssistantStatus.listening),
      );

      // Final speech is empty
      fakeInput.onFinalCallback?.call('   ');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = container.read(assistantNotifierProvider);
      expect(state.status, equals(AssistantStatus.error));
      expect(state.errorReason, equals(AssistantErrorReason.noSpeech));
      expect(state.errorMessage, contains('Onnum kekkala'));
    });

    test('6. Text fallback uses the exact same pipeline', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(assistantNotifierProvider.notifier);
      await notifier.processUserQuery('10 sugar packets sell aayiduchu');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final state = container.read(assistantNotifierProvider);
      expect(fakeEngine.lastQuery, equals('10 sugar packets sell aayiduchu'));
      expect(state.messages.length, equals(2));
      expect(
        state.messages.first.text,
        equals('10 sugar packets sell aayiduchu'),
      );
      expect(state.status, equals(AssistantStatus.speaking));
    });

    test(
      '7. Language selector changes the locale passed to recognizer and persists',
      () async {
        final container = createContainer();
        addTearDown(container.dispose);

        final notifier = container.read(assistantNotifierProvider.notifier);

        // Default is English
        expect(
          container.read(assistantNotifierProvider).currentLanguage,
          equals(AppLanguage.english),
        );

        // Switch to Tamil
        await notifier.setLanguage(AppLanguage.tamil);
        expect(
          container.read(assistantNotifierProvider).currentLanguage,
          equals(AppLanguage.tamil),
        );

        // Tap mic and verify locale passed to recognizer
        await notifier.tapMic();
        expect(fakeInput.lastLocaleId, equals('ta-IN'));

        // Verify preference was persisted under new key app_language_v2
        expect(
          prefs.getString('app_language_v2'),
          equals(AppLanguage.tamil.name),
        );
      },
    );

    test('8. Replay last answer speaks latest assistant message', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(assistantNotifierProvider.notifier);

      await notifier.processUserQuery('Test query');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      fakeOutput.simulateSpeechFinished();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(
        container.read(assistantNotifierProvider).status,
        equals(AssistantStatus.idle),
      );

      final initialSpeakCount = fakeOutput.speakCount;
      await notifier.replayLastAnswer();
      expect(fakeOutput.speakCount, equals(initialSpeakCount + 1));
      expect(fakeOutput.lastSpokenText, equals('Test reply from assistant'));
    });
  });
}
