import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stock_mind/domain/voice/voice.dart';
import 'package:stock_mind/presentation/assistant/assistant_screen.dart';
import '../voice/assistant_notifier_test.dart';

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

  Widget buildTestWidget() {
    return ProviderScope(
      overrides: [
        speechInputServiceProvider.overrideWithValue(fakeInput),
        speechOutputServiceProvider.overrideWithValue(fakeOutput),
        assistantEngineProvider.overrideWithValue(fakeEngine),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MaterialApp(
        home: AssistantScreen(),
      ),
    );
  }

  group('AssistantScreen Widget Tests', () {
    testWidgets('Assistant screen displays mic button, chips, and empty state hero',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify AppBar title
      expect(find.text('AI Assistant'), findsOneWidget);

      // Verify Empty State Hero text
      expect(find.text('Pesunga, naan kekkuren'), findsOneWidget);

      // Verify Suggestion Chips
      expect(find.text('Innaiku evlo sales aachu?'), findsOneWidget);
      expect(find.text('Endha products low stock-la irukku?'), findsOneWidget);
      expect(find.text('Enna products order pannanum?'), findsOneWidget);

      // Drag chips horizontally to reveal the remaining chips
      await tester.drag(find.byKey(const Key('chips_list_view')), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(find.text('10 sugar packets sell aayiduchu'), findsOneWidget);

      // Verify Large Mic Button and status label
      expect(find.text('Pesunga'), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsWidgets);

      // Verify Text Field Fallback and Send Button
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
    });

    testWidgets('Tapping a suggestion chip sends it to the assistant pipeline',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Tap on a suggestion chip
      await tester.tap(find.text('Innaiku evlo sales aachu?'));
      await tester.pumpAndSettle();

      // Verify user query and assistant reply are rendered in chat bubbles
      expect(find.text('Innaiku evlo sales aachu?'), findsWidgets);
      expect(find.text('Test reply from assistant'), findsOneWidget);
    });

    testWidgets('Typing into text fallback field sends query through same pipeline',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Enter text in fallback field
      await tester.enterText(find.byType(TextField), 'Rice 5kg price enna?');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();

      // Verify user query and assistant reply appear in chat
      expect(find.text('Rice 5kg price enna?'), findsOneWidget);
      expect(find.text('Test reply from assistant'), findsOneWidget);
    });

    testWidgets('Language toggle switches between Tanglish and Tamil',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Initially shows Tanglish
      expect(find.text('Tanglish'), findsOneWidget);

      // Tap language toggle
      await tester.tap(find.text('Tanglish'));
      await tester.pumpAndSettle();

      // Now shows Tamil
      expect(find.text('தமிழ்'), findsOneWidget);
    });
  });
}
