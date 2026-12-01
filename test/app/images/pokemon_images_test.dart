import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/images/pokemon_images.dart';

class _MockCacheManager extends Mock implements BaseCacheManager;

void main() {
  const url = 'https://example.com/25';

  group(PokemonImages, () {
    late BaseCacheManager cacheManager;

    setUp(() => cacheManager = _MockCacheManager());

    group('platform', () {
      // A widget test, like the app: creating the cache asks the platform
      // for its directories.
      testWidgets('off Web, keeps the images in a disk cache, decodes them '
          'at the size shown', (tester) async {
        final images = PokemonImages.platform();

        expect(images.cacheManager, isA<CacheManager>());
        expect(images.decodesAtDisplaySize, isTrue);
      });
    });

    group('bitmap', () {
      test('goes through the image cache, decoded to fit the size shown', () {
        final image = PokemonImages(cacheManager: cacheManager)
            .bitmap(url, 552);

        final resized = image as ResizeImage;
        expect(resized.width, 552);
        expect(resized.height, 552);
        // A wide or tall image is not stretched into the square.
        expect(resized.policy, ResizeImagePolicy.fit);
        final cached = resized.imageProvider as CachedNetworkImageProvider;
        expect(cached.url, url);
        expect(cached.cacheManager, same(cacheManager));
      });

      test('is not resized where the browser decodes it', () {
        final image = PokemonImages(
          cacheManager: cacheManager,
          decodesAtDisplaySize: false,
        ).bitmap(url, 552);

        expect(image, isA<CachedNetworkImageProvider>());
      });
    });
  });
}
