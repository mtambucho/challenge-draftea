import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_list_image.dart';

import '../../../flutter_test_config.dart';
import '../../../helpers/helpers.dart';

/// An image that fails to load, as a missing artwork or network does.
class _FailingImage extends ImageProvider<_FailingImage> {
  const new();

  @override
  Future<_FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future.error(Exception('no image')));
}

void main() {
  group(PokemonListImage, () {
    const url = 'https://example.com/official-artwork/25.png';

    late TestPokemonImages images;
    setUp(() => images = TestPokemonImages());

    Future<void> pumpImage(WidgetTester tester) async {
      await tester.pumpApp(
        const Center(child: PokemonListImage(url: url)),
        images: images,
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    testWidgets('draws the artwork, decoded at the size of the square in '
        'pixels', (tester) async {
      final requested = <(String, int)>[];
      images.bitmapFor = (url, size) {
        if (!requested.contains((url, size))) requested.add((url, size));
        return TestBitmap(url);
      };

      await pumpImage(tester);

      final pixels = (PokemonListImage.size * tester.view.devicePixelRatio)
          .round();
      expect(requested, [(url, pixels)]);
      expect(
        tester.getSize(find.byType(Image)),
        const Size.square(PokemonListImage.size),
      );
      expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    });

    testWidgets('shows a placeholder when the artwork does not load', (
      tester,
    ) async {
      images.bitmapFor = (_, _) => const _FailingImage();

      await pumpImage(tester);

      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    });

    testWidgets('is left out of the screen reader', (tester) async {
      await pumpImage(tester);

      expect(
        tester.widget<Image>(find.byType(Image)).excludeFromSemantics,
        isTrue,
      );
    });
  });
}
