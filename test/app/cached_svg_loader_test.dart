import 'dart:io' show SocketException;
import 'dart:typed_data';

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

    Future<FileInfo> saved({required Duration validFor}) async {
      final file = await MemoryCacheSystem().createFile('25.svg');
      await file.writeAsString(svgText);
      return FileInfo(
        file,
        FileSource.Cache,
        DateTime.now().add(validFor),
        url,
      );
    }

    Future<ByteData> load() =>
        CachedSvgLoader(url, cacheManager: cacheManager).loadBytes(null);

    test('uses a saved SVG that is still valid, without the network', () async {
      final info = await saved(validFor: const Duration(minutes: 1));
      when(() => cacheManager.getFileFromCache(url))
          .thenAnswer((_) async => info);

      expect((await load()).lengthInBytes, greaterThan(0));
      verifyNever(() => cacheManager.downloadFile(url));
    });

    test('uses a saved SVG past its max-age, so it shows offline, and '
        'refreshes it in the background', () async {
      final info = await saved(validFor: const Duration(minutes: -10));
      when(() => cacheManager.getFileFromCache(url))
          .thenAnswer((_) async => info);
      // No network: the refresh fails and the saved copy still loads.
      when(() => cacheManager.downloadFile(url))
          .thenAnswer((_) => Future.error(const SocketException('offline')));

      expect((await load()).lengthInBytes, greaterThan(0));
      verify(() => cacheManager.downloadFile(url)).called(1);
    });

    test('downloads an SVG never saved', () async {
      final info = await saved(validFor: const Duration(days: 1));
      when(() => cacheManager.getFileFromCache(url))
          .thenAnswer((_) async => null);
      when(() => cacheManager.downloadFile(url)).thenAnswer((_) async => info);

      expect((await load()).lengthInBytes, greaterThan(0));
    });

    test('fails when an SVG never saved cannot be downloaded, such as on a '
        '404', () async {
      when(() => cacheManager.getFileFromCache(url))
          .thenAnswer((_) async => null);
      when(() => cacheManager.downloadFile(url))
          .thenThrow(const HttpExceptionWithStatus(404, 'Not found'));

      await expectLater(load(), throwsA(isA<HttpExceptionWithStatus>()));
    });

    test('equals another loader of the same SVG, so a rebuilt card does not '
        'load it again', () {
      expect(
        CachedSvgLoader(url, cacheManager: cacheManager),
        CachedSvgLoader(url, cacheManager: cacheManager),
      );
      expect(
        CachedSvgLoader(url, cacheManager: cacheManager),
        isNot(
          CachedSvgLoader(
            'https://example.com/6.svg',
            cacheManager: cacheManager,
          ),
        ),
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
