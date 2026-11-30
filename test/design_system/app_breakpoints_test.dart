import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  group(AppBreakpoints, () {
    group('listColumns', () {
      const cases = <({double width, int normal, int largeText})>[
        (width: 360, normal: 2, largeText: 1),
        (width: 599, normal: 2, largeText: 1),
        (width: 600, normal: 4, largeText: 2),
        (width: 839, normal: 4, largeText: 2),
        (width: 840, normal: 5, largeText: 3),
        (width: 1199, normal: 5, largeText: 3),
        (width: 1200, normal: 6, largeText: 3),
        (width: 1920, normal: 6, largeText: 3),
      ];

      for (final c in cases) {
        test('returns ${c.normal} columns at ${c.width} dp', () {
          expect(AppBreakpoints.listColumns(width: c.width), c.normal);
        });

        test(
          'returns ${c.largeText} columns at ${c.width} dp with large text',
          () {
            expect(
              AppBreakpoints.listColumns(width: c.width, textScale: 2),
              c.largeText,
            );
          },
        );
      }

      test('keeps the normal layout at exactly the large text threshold', () {
        expect(
          AppBreakpoints.listColumns(
            width: 360,
            textScale: AppBreakpoints.largeTextScale,
          ),
          2,
        );
      });
    });

    group('detailIsSideBySide', () {
      test('is false below the medium width', () {
        expect(AppBreakpoints.detailIsSideBySide(599), isFalse);
      });

      test('is true from the medium width, as on a phone in landscape', () {
        expect(AppBreakpoints.detailIsSideBySide(600), isTrue);
        expect(AppBreakpoints.detailIsSideBySide(844), isTrue);
      });
    });
  });
}
