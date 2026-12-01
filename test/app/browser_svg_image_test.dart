import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';

void main() {
  group(BrowserSvgImage, () {
    const url = 'https://example.com/dream-world/25.svg';

    group('==', () {
      test('is equal for the same URL and size, so the image cache shares '
          'it', () {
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
      });
    });

    group('obtainKey', () {
      test('is the image itself', () async {
        const image = BrowserSvgImage(url, 360);
        expect(await image.obtainKey(ImageConfiguration.empty), same(image));
      });
    });

    group('loadImage', () {
      testWidgets('fails off Web, where the browser does not draw it', (
        tester,
      ) async {
        const image = BrowserSvgImage(url, 360);
        final completer = image.loadImage(
          image,
          (buffer, {getTargetSize}) => throw UnimplementedError(),
        );
        Object? failure;
        completer.addListener(
          ImageStreamListener(
            (_, _) {},
            onError: (error, _) => failure = error,
          ),
        );
        await tester.idle();

        expect(failure, isUnsupportedError);
      });
    });
  });
}
