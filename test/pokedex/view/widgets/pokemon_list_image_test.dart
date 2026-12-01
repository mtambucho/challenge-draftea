import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_list_image.dart';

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

void main() {
  group(PokemonListImage, () {
    const url = 'https://example.com/dream-world/25.svg';
    const fallbackUrl = 'https://example.com/official-artwork/25.png';

    tearDown(() => PokemonListImage.svgLoaderFor = cachedSvgLoader);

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
      PokemonListImage.svgLoaderFor = (url) {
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

    testWidgets('shows the official artwork, through the image cache, when '
        'the SVG does not load', (tester) async {
      PokemonListImage.svgLoaderFor = (_) => const _FailingLoader();

      await pumpImage(tester);

      final fallback = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(fallback.imageUrl, fallbackUrl);
      expect(fallback.cacheManager, isNotNull);
      expect(fallback.cacheManager, same(pokemonImageCacheManager));
    });

    testWidgets('is left out of the screen reader', (tester) async {
      PokemonListImage.svgLoaderFor = (_) => const SvgStringLoader(_svg);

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
