import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/image_cache.dart';

class _MockCacheManager extends Mock implements BaseCacheManager;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cachedSvgLoader', () {
    // A widget test, like the app: creating the cache asks the platform for
    // its directories.
    testWidgets('goes through the image cache on iOS and Android', (
      tester,
    ) async {
      final loader = cachedSvgLoader('https://example.com/25.svg');

      expect(loader, isA<CachedSvgLoader>());
      expect(
        (loader as CachedSvgLoader).cacheManager,
        same(pokemonImageCacheManager),
      );
    });
  });

  group(CachedSvgLoader, () {
    const url = 'https://example.com/25.svg';
    const svgText =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"> '
        '<rect width="10" height="10" fill="#ffcc00"/></svg>';

    late _MockCacheManager cacheManager;

    setUp(() {
      cacheManager = _MockCacheManager();
      // Compiled SVGs are kept by url across tests.
      svg.cache.clear();
    });

    test('loads the SVG from the cache manager', () async {
      final file = await MemoryCacheSystem().createFile('25.svg');
      await file.writeAsString(svgText);
      when(() => cacheManager.getSingleFile(url)).thenAnswer((_) async => file);

      final bytes = await CachedSvgLoader(
        url,
        cacheManager: cacheManager,
      ).loadBytes(null);

      expect(bytes.lengthInBytes, greaterThan(0));
      verify(() => cacheManager.getSingleFile(url)).called(1);
    });

    test('fails when the download fails, such as on a 404', () async {
      when(() => cacheManager.getSingleFile(url))
          .thenThrow(const HttpExceptionWithStatus(404, 'Not found'));

      await expectLater(
        CachedSvgLoader(url, cacheManager: cacheManager).loadBytes(null),
        throwsA(isA<HttpExceptionWithStatus>()),
      );
    });

    test('is keyed by its url, so each SVG is compiled once', () {
      final a = CachedSvgLoader(url, cacheManager: cacheManager);
      final b = CachedSvgLoader(url, cacheManager: cacheManager);
      final other = CachedSvgLoader(
        'https://example.com/6.svg',
        cacheManager: cacheManager,
      );

      expect(a.cacheKey(null), b.cacheKey(null));
      expect(a.cacheKey(null), isNot(other.cacheKey(null)));
    });
  });
}
