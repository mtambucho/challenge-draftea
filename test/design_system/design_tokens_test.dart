import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

/// Checks the Dart tokens against `design/tokens.json`, the source of truth.
void main() {
  group('design tokens', () {
    late Map<String, dynamic> tokens;

    Color hex(String value) {
      return Color(int.parse('FF${value.substring(1)}', radix: 16));
    }

    setUpAll(() {
      tokens = jsonDecode(
        File('design/tokens.json').readAsStringSync(),
      ) as Map<String, dynamic>;
    });

    test('base colours match the design file', () {
      final color = tokens['color'] as Map<String, dynamic>;
      final palette = AppPalette.dark;

      expect(palette.bg, hex(color['bg'] as String));
      expect(palette.surface1, hex(color['surface1'] as String));
      expect(palette.surface2, hex(color['surface2'] as String));
      expect(palette.surface3, hex(color['surface3'] as String));
      expect(palette.text, hex(color['text'] as String));
      expect(palette.textSecondary, hex(color['text2'] as String));
      expect(palette.textTertiary, hex(color['text3'] as String));
      expect(palette.accent, hex(color['accent'] as String));
      expect(palette.onAccent, hex(color['onAccent'] as String));
      expect(palette.warning, hex(color['warning'] as String));
      expect(palette.warningBg, hex(color['warningBg'] as String));
      expect(palette.error, hex(color['error'] as String));
      expect(palette.info, hex(color['info'] as String));
      expect(palette.focusRing, hex(color['focusRing'] as String));
    });

    test('list tints match the design file, in order', () {
      final list = tokens['listTintPalette'] as Map<String, dynamic>;
      final expected = (list['palette'] as List<dynamic>)
          .map((value) => hex(value as String))
          .toList();

      expect(AppPalette.dark.listTints, expected);
    });

    test('every type colour and its text colour match the design file', () {
      final types = tokens['type'] as Map<String, dynamic>;
      final palette = AppPalette.dark;

      expect(palette.typeColors.keys.toSet(), types.keys.toSet());
      for (final entry in types.entries) {
        final token = entry.value as Map<String, dynamic>;
        final colors = palette.typeColorsOf(entry.key);

        expect(
          colors.background,
          hex(token['color'] as String),
          reason: '${entry.key} background',
        );
        expect(
          colors.foreground,
          hex(token['on'] as String),
          reason: '${entry.key} text',
        );
      }
    });
  });

  group(AppTheme, () {
    test('body text has no tracking, as in the design file', () {
      final textTheme = AppTheme.dark.textTheme;

      expect(textTheme.bodyLarge?.letterSpacing, 0);
      expect(textTheme.bodyMedium?.letterSpacing, 0);
    });

    test('display and body slots use the design font families', () {
      final textTheme = AppTheme.dark.textTheme;

      expect(textTheme.displayMedium?.fontFamily, AppTextStyle.displayFamily);
      expect(textTheme.titleSmall?.fontFamily, AppTextStyle.displayFamily);
      expect(textTheme.bodyMedium?.fontFamily, AppTextStyle.bodyFamily);
      expect(textTheme.labelMedium?.fontFamily, AppTextStyle.bodyFamily);
    });
  });
}
