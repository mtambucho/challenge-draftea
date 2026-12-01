import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';

void main() {
  group(BrowserSvgImage, () {
    const url = 'https://example.com/dream-world/25.svg';

    test(
      'is equal for the same URL and size, so the image cache shares it',
      () {
        expect(
          const BrowserSvgImage(url, 360),
          const BrowserSvgImage(url, 360),
        );
        expect(
          const BrowserSvgImage(url, 360),
          isNot(const BrowserSvgImage(url, 240)),
        );
        expect(
          const BrowserSvgImage(url, 360),
          isNot(const BrowserSvgImage('$url?x', 360)),
        );
      },
    );

    testWidgets('fails off Web, where the browser does not draw it', (
      tester,
    ) async {
      final completer = const BrowserSvgImage(url, 360).loadImage(
        const BrowserSvgImage(url, 360),
        (buffer, {getTargetSize}) => throw UnimplementedError(),
      );
      Object? failure;
      completer.addListener(
        ImageStreamListener((_, _) {}, onError: (error, _) => failure = error),
      );
      await tester.idle();

      expect(failure, isUnsupportedError);
    });
  });
}
