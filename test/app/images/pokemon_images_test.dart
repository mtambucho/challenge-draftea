import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/images/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/images/cached_svg_loader.dart';
import 'package:pokedex/app/images/pokemon_images.dart';

import '../../flutter_test_config.dart';

class _MockCacheManager extends Mock implements BaseCacheManager;

final Uint8List _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwACh'
  'wGA60e6kgAAAABJRU5ErkJggg==',
);

/// An image that fails to load.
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

/// An SVG that does not exist, or cannot be downloaded.
class _FailingSvg extends BytesLoader {
  const new();

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      Future.error(Exception('no svg'));
}

/// The real checks of [PokemonImages] over sources the test hands in.
class _Images extends PokemonImages {
  new({this.image, this.svg, super.drawsSvgInBrowser = false});

  final ImageProvider? image;
  final BytesLoader? svg;

  @override
  ImageProvider? browserSvg(String url, int size) =>
      drawsSvgInBrowser ? image : null;

  @override
  BytesLoader svgLoader(String url) => svg!;

  @override
  ImageProvider bitmap(String url, int size) => image!;

  @override
  ImageProvider animated(String url, int size) => image!;
}

void main() {
  const url = 'https://example.com/25';

  group(PokemonImages, () {
    late BaseCacheManager cacheManager;

    setUp(() => cacheManager = _MockCacheManager());

    group('platform', () {
      // A widget test, like the app: creating the cache asks the platform
      // for its directories.
      testWidgets('off Web, keeps the images in a disk cache, decodes them '
          'at the size shown and leaves the SVGs to flutter_svg', (
        tester,
      ) async {
        final images = PokemonImages.platform();

        expect(images.cacheManager, isA<CacheManager>());
        expect(images.decodesAtDisplaySize, isTrue);
        expect(images.drawsSvgInBrowser, isFalse);
      });
    });

    group('bitmap', () {
      test('goes through the image cache, decoded at the size shown', () {
        final image = PokemonImages(cacheManager: cacheManager)
            .bitmap(url, 552);

        final resized = image as ResizeImage;
        expect(resized.width, 552);
        expect(resized.height, 552);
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

    group('animated', () {
      test('stays in memory only, decoded at the size shown', () {
        final image = PokemonImages(cacheManager: cacheManager)
            .animated(url, 552);

        final resized = image as ResizeImage;
        expect(resized.width, 552);
        expect(resized.imageProvider, isA<NetworkImage>());
        expect((resized.imageProvider as NetworkImage).url, url);
      });
    });

    group('svgLoader', () {
      test('goes through the image cache', () {
        final loader = PokemonImages(cacheManager: cacheManager).svgLoader(url);

        expect(loader, CachedSvgLoader(url, cacheManager: cacheManager));
      });

      test('without a cache, loads from the network', () {
        expect(const PokemonImages().svgLoader(url), isA<SvgNetworkLoader>());
      });
    });

    group('browserSvg', () {
      test('off Web there is none: flutter_svg draws the SVG', () {
        expect(const PokemonImages().browserSvg(url, 240), isNull);
      });

      test('on Web the browser draws it, at the size in pixels', () {
        expect(
          const PokemonImages(drawsSvgInBrowser: true).browserSvg(url, 240),
          const BrowserSvgImage(url, 240),
        );
      });
    });

    group('loadsBitmap and loadsAnimated', () {
      testWidgets('are true for an image that delivers a frame', (
        tester,
      ) async {
        final images = _Images(image: MemoryImage(_transparentPng));

        final loaded = await tester.runAsync(
          () async => [
            await images.loadsBitmap(url, 1),
            await images.loadsAnimated(url, 1),
          ],
        );

        expect(loaded, [true, true]);
      });

      testWidgets('are false for an image that fails', (tester) async {
        final images = _Images(image: const _FailingImage());

        final loaded = await tester.runAsync(
          () async => [
            await images.loadsBitmap(url, 1),
            await images.loadsAnimated(url, 1),
          ],
        );

        expect(loaded, [false, false]);
      });
    });

    group('loadsSvg', () {
      testWidgets('is true for an SVG that flutter_svg loads', (tester) async {
        final images = _Images(svg: const TestSvg(url));

        expect(await tester.runAsync(() => images.loadsSvg(url, 1)), isTrue);
      });

      testWidgets('is false for an SVG that does not load', (tester) async {
        final images = _Images(svg: const _FailingSvg());

        expect(await tester.runAsync(() => images.loadsSvg(url, 1)), isFalse);
      });

      testWidgets('on Web, asks the browser and not flutter_svg', (
        tester,
      ) async {
        final drawn = _Images(
          image: MemoryImage(_transparentPng),
          svg: const _FailingSvg(),
          drawsSvgInBrowser: true,
        );
        final failed = _Images(
          image: const _FailingImage(),
          svg: const TestSvg(url),
          drawsSvgInBrowser: true,
        );

        final loaded = await tester.runAsync(
          () async => [
            await drawn.loadsSvg(url, 1),
            await failed.loadsSvg(url, 1),
          ],
        );

        expect(loaded, [true, false]);
      });
    });
  });
}
