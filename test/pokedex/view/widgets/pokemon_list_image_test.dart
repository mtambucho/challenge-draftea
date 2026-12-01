import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_list_image.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

import '../../../helpers/helpers.dart';

const _svg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"> '
    '<rect width="10" height="10" fill="#ffcc00"/></svg>';

/// An SVG loader that always fails, as a 404 or a missing network does.
class _FailingLoader extends SvgLoader<void> {
  const new();

  @override
  Future<void> prepareMessage(BuildContext? context) =>
      Future.error(Exception('no svg'));

  @override
  String provideSvg(void message) => '';
}

final Uint8List _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwACh'
  'wGA60e6kgAAAABJRU5ErkJggg==',
);

/// An image that fails to load, as an SVG the browser cannot draw.
class _FailingImage extends ImageProvider<_FailingImage> {
  const new();

  @override
  Future<_FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Future.error(Exception('no svg')));
}

void main() {
  group(PokemonListImage, () {
    const url = 'https://example.com/dream-world/25.svg';
    const fallbackUrl = 'https://example.com/official-artwork/25.png';

    final original = svgLoaderFor;
    final originalBrowserSvg = browserSvgImageFor;
    tearDown(() {
      svgLoaderFor = original;
      browserSvgImageFor = originalBrowserSvg;
    });

    Future<void> pumpImage(WidgetTester tester) async {
      await tester.pumpApp(
        const Center(
          child: PokemonListImage(url: url, fallbackUrl: fallbackUrl),
        ),
      );
      // The SVG loads and compiles outside the test clock.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    testWidgets('draws the SVG when it loads', (tester) async {
      final requested = <String>[];
      svgLoaderFor = (url) {
        requested.add(url);
        return const SvgStringLoader(_svg);
      };

      await pumpImage(tester);

      expect(requested, [url]);
      expect(find.byType(SvgPicture), findsOneWidget);
      expect(find.byType(CachedNetworkImage), findsNothing);
      expect(
        tester.getSize(find.byType(SvgPicture)),
        const Size.square(PokemonListImage.size),
      );
    });

    testWidgets('draws the SVG as a bitmap reused on every frame', (
      tester,
    ) async {
      svgLoaderFor = (_) => const SvgStringLoader(_svg);

      await pumpImage(tester);

      expect(
        tester.widget<SvgPicture>(find.byType(SvgPicture)).renderingStrategy,
        RenderingStrategy.raster,
      );
    });

    testWidgets('shows the official artwork, through the image cache, when '
        'the SVG does not load', (tester) async {
      svgLoaderFor = (_) => const _FailingLoader();

      await pumpImage(tester);

      final fallback = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(fallback.imageUrl, fallbackUrl);
      expect(fallback.cacheManager, isNotNull);
      expect(fallback.cacheManager, same(pokemonImageCacheManager));
    });

    testWidgets('off Web, flutter_svg draws it, not the browser', (
      tester,
    ) async {
      expect(browserSvgImageFor, isNull);
    });

    group('on Web', () {
      testWidgets('shows the SVG drawn by the browser, at the size of the '
          'square in pixels, without flutter_svg', (tester) async {
        final compiled = <String>[];
        svgLoaderFor = (url) {
          compiled.add(url);
          return const SvgStringLoader(_svg);
        };
        final requested = <(String, int)>[];
        final drawn = MemoryImage(_transparentPng);
        browserSvgImageFor = (url, size) {
          requested.add((url, size));
          return drawn;
        };

        await pumpImage(tester);

        final pixels = (PokemonListImage.size * tester.view.devicePixelRatio)
            .round();
        expect(requested, [(url, pixels)]);
        final image = tester.widget<Image>(find.byType(Image));
        expect(image.image, same(drawn));
        expect(
          tester.getSize(find.byType(Image)),
          const Size.square(PokemonListImage.size),
        );
        expect(find.byType(SvgPicture), findsNothing);
        expect(compiled, isEmpty);
      });

      testWidgets('shows the official artwork when the browser cannot draw '
          'the SVG', (tester) async {
        browserSvgImageFor = (_, _) => const _FailingImage();

        await pumpImage(tester);

        final fallback = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(fallback.imageUrl, fallbackUrl);
      });
    });

    testWidgets('is left out of the screen reader', (tester) async {
      svgLoaderFor = (_) => const SvgStringLoader(_svg);

      await pumpImage(tester);

      expect(
        find.ancestor(
          of: find.byType(SvgPicture),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    });
  });
}
