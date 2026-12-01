import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_sprite.dart';

import '../helpers/helpers.dart';

void main() {
  group(ImageCacheLimits, () {
    test('keeps up to 2,000 files for 30 days (spec, F3)', () {
      expect(ImageCacheLimits.maxFiles, 2000);
      expect(ImageCacheLimits.maxAge, const Duration(days: 30));
    });
  });

  group('pokemonImageCacheManager on iOS and Android', () {
    testWidgets('is the cache the sprite uses', (tester) async {
      await tester.pumpApp(
        const PokemonSprite(url: 'https://example.com/1.png'),
      );

      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.cacheManager, isNotNull);
      expect(image.cacheManager, same(pokemonImageCacheManager));
    });
  });
}
