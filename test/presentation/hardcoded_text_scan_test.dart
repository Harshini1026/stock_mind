import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/presentation contains minimal unlocalized hard-coded Text literals', () {
    final presentationDir = Directory('lib/presentation');
    expect(presentationDir.existsSync(), isTrue);

    final dartFiles = presentationDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    // Set of allowed literal strings that don't need localization (symbols, numbers, brand name)
    final allowedLiterals = <String>{
      'StockMind',
      '₹',
      '%',
      '+',
      '-',
      '/',
      '•',
      '×',
      ':',
      ',',
      '.',
      ' - ',
      ' : ',
      ' / ',
      '...',
      '0',
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '0.0',
      '0.00',
      '₹0',
      '₹0.00',
      '₹0.0',
      '',
      ' ',
    };

    // Regex to match Text('...') or Text("...") where literal contains plain letters without variable interpolation
    // e.g. Text('Some text') or Text("Some text")
    final textLiteralRegex = RegExp(r'''Text\(\s*['"]([^'"\$]+)['"]''');

    final violations = <String>[];

    for (final file in dartFiles) {
      // Allowlist developer/debug screen for Gemini API keys
      if (file.path.contains('assistant_settings_screen.dart')) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        // Skip comment lines
        final trimmed = line.trim();
        if (trimmed.startsWith('//') || trimmed.startsWith('/*') || trimmed.startsWith('*')) {
          continue;
        }

        final matches = textLiteralRegex.allMatches(line);
        for (final match in matches) {
          final literal = match.group(1)?.trim() ?? '';
          if (literal.isEmpty) continue;
          if (allowedLiterals.contains(literal)) continue;
          // Allow if it's pure numbers, currency or punctuation
          if (RegExp(r'^[₹\d\s\.,\+\-%/•×:()#_]+$').hasMatch(literal)) continue;
          // Allow single character symbols / emojis
          if (literal.length == 1) continue;

          violations.add('${file.path}:${i + 1} -> "$literal"');
        }
      }
    }

    if (violations.isNotEmpty) {
      // Print all violations for debugging
      // ignore: avoid_print
      print('=== FOUND ${violations.length} VIOLATIONS ===');
      for (final v in violations) {
        // ignore: avoid_print
        print(v);
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'All user-facing strings in lib/presentation should use context.l10n or AssistantStrings.',
    );
  });

  test('lib/presentation contains no raw Tanglish words or phrases', () {
    final presentationDir = Directory('lib/presentation');
    final dartFiles = presentationDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    final tanglishPatterns = [
      RegExp(r'\b(laabam|nashtam|aayiduchu|irukku|panunga|innaiku|mudiyala|mudiyadhu|kudunga)\b', caseSensitive: false),
    ];

    final violations = <String>[];
    for (final file in dartFiles) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trim();
        if (trimmed.startsWith('//') || trimmed.startsWith('/*') || trimmed.startsWith('*')) {
          continue;
        }
        for (final pattern in tanglishPatterns) {
          if (pattern.hasMatch(line)) {
            violations.add('${file.path}:${i + 1} -> "${line.trim()}"');
          }
        }
      }
    }

    if (violations.isNotEmpty) {
      // ignore: avoid_print
      print('=== FOUND ${violations.length} TANGLISH VIOLATIONS ===');
      for (final v in violations) {
        // ignore: avoid_print
        print(v);
      }
    }

    expect(violations, isEmpty, reason: 'lib/presentation must not contain raw Tanglish text.');
  });

  test('lib/presentation contains no unlocalized transaction, order, or tanglish tokens in UI text', () {
    final presentationDir = Directory('lib/presentation');
    final dartFiles = presentationDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    // Forbidden patterns in Text widgets or visible UI code:
    // 'Sale #', 'Draft #', ' items', 'Cash', 'Mon', 'Latest', 'Tanglish'
    final forbiddenUiPatterns = [
      RegExp(r'''Text\(\s*['"].*Sale\s*#'''),
      RegExp(r'''Text\(\s*['"].*Draft\s*#'''),
      RegExp(r'''Text\(\s*['"][^'"]*\bitems\b[^'"]*['"]'''),
      RegExp(r'''Text\(\s*['"]Cash['"]'''),
      RegExp(r'''Text\(\s*['"]Mon['"]'''),
      RegExp(r'''Text\(\s*['"]Latest['"]'''),
      RegExp(r'\bTanglish\b', caseSensitive: false),
    ];

    final violations = <String>[];
    for (final file in dartFiles) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final trimmed = line.trim();
        if (trimmed.startsWith('//') || trimmed.startsWith('/*') || trimmed.startsWith('*')) {
          continue;
        }
        for (final pattern in forbiddenUiPatterns) {
          if (pattern.hasMatch(line)) {
            violations.add('${file.path}:${i + 1} -> "${line.trim()}"');
          }
        }
      }
    }

    if (violations.isNotEmpty) {
      // ignore: avoid_print
      print('=== FOUND ${violations.length} FORBIDDEN TOKEN VIOLATIONS ===');
      for (final v in violations) {
        // ignore: avoid_print
        print(v);
      }
    }

    expect(
      violations,
      isEmpty,
      reason: 'lib/presentation must not contain unlocalized Sale #, Draft #, items, Cash, Mon, Latest, or Tanglish.',
    );
  });
}
