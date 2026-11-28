import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Theme color hygiene test: No hardcoded colors or AppColors outside lib/core/theme', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue, reason: 'lib directory must exist');

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();

    final violations = <String>[];

    // Regex for forbidden patterns
    final appColorsRegex = RegExp(r'\bAppColors\.');
    final materialColorsRegex = RegExp(r'\bColors\.[a-zA-Z]');
    final literalColorRegex = RegExp(r'\bColor\(0x[0-9a-fA-F]+');

    for (final file in dartFiles) {
      // Normalize path to forward slashes
      final normalizedPath = file.path.replaceAll(r'\', '/');

      // Skip the theme definition package itself
      if (normalizedPath.contains('lib/core/theme/')) {
        continue;
      }

      final lines = file.readAsLinesSync();
      for (int i = 0; i < lines.length; i++) {
        final line = lines[i];
        final lineNum = i + 1;

        // Allowlist legitimate active mic amber/orange listening pulse in mic_button.dart
        if (normalizedPath.endsWith('lib/presentation/common/mic_button.dart') &&
            line.contains('Listening amber/orange pulse')) {
          continue;
        }
        if (normalizedPath.endsWith('lib/presentation/common/mic_button.dart') &&
            line.contains('const Color(0xFFE65100)')) {
          continue;
        }

        if (appColorsRegex.hasMatch(line)) {
          violations.add('$normalizedPath:$lineNum - AppColors reference forbidden: ${line.trim()}');
        }
        if (materialColorsRegex.hasMatch(line)) {
          violations.add('$normalizedPath:$lineNum - Material Colors.* reference forbidden: ${line.trim()}');
        }
        if (literalColorRegex.hasMatch(line)) {
          violations.add('$normalizedPath:$lineNum - Literal Color(0x...) reference forbidden: ${line.trim()}');
        }
      }
    }

    if (violations.isNotEmpty) {
      fail(
        'Found ${violations.length} theme color hygiene violation(s):\n'
        '${violations.join('\n')}\n\n'
        'Replace all hardcoded colors with Theme.of(context).colorScheme, '
        'textTheme, and context.semanticColors.',
      );
    }
  });
}
