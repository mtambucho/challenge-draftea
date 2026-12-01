import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/app/images/pokemon_images.dart';

import '../flutter_test_config.dart';

/// The [PokemonImages] of widget tests: every SVG is the local [TestSvg],
/// drawn by `flutter_svg`, so nothing reaches the image cache or the
/// network. A test replaces the source it cares about.
class TestPokemonImages extends PokemonImages {
  new({super.cacheManager}) : super(drawsSvgInBrowser: false);

  /// The loader of every SVG.
  BytesLoader Function(String url) svgLoaderFor = TestSvg.new;

  /// With one, the "browser" draws every SVG, as on Web.
  ImageProvider Function(String url, int size)? browserSvgFor;

  /// The still bitmap of every URL; without one, the real provider.
  ImageProvider Function(String url, int size)? bitmapFor;

  /// The animated image of every URL; without one, the real provider.
  ImageProvider Function(String url, int size)? animatedFor;

  @override
  ImageProvider? browserSvg(String url, int size) =>
      browserSvgFor?.call(url, size);

  @override
  BytesLoader svgLoader(String url) => svgLoaderFor(url);

  @override
  ImageProvider bitmap(String url, int size) =>
      bitmapFor?.call(url, size) ?? super.bitmap(url, size);

  @override
  ImageProvider animated(String url, int size) =>
      animatedFor?.call(url, size) ?? super.animated(url, size);
}
