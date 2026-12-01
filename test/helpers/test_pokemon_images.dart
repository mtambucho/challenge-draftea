import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/app/images/pokemon_images.dart';

import '../flutter_test_config.dart';

/// The [PokemonImages] of widget tests: every SVG is the local [TestSvg],
/// drawn by `flutter_svg`, and every bitmap the local [TestBitmap], so
/// nothing reaches the image cache or the network. A test replaces the
/// source it cares about.
class TestPokemonImages extends PokemonImages {
  new({super.cacheManager}) : super(drawsSvgInBrowser: false);

  /// The loader of every SVG.
  BytesLoader Function(String url) svgLoaderFor = TestSvg.new;

  /// With one, the "browser" draws every SVG, as on Web.
  ImageProvider Function(String url, int size)? browserSvgFor;

  /// The still bitmap of every URL.
  ImageProvider Function(String url, int size) bitmapFor = (url, _) =>
      TestBitmap(url);

  @override
  ImageProvider? browserSvg(String url, int size) =>
      browserSvgFor?.call(url, size);

  @override
  BytesLoader svgLoader(String url) => svgLoaderFor(url);

  @override
  ImageProvider bitmap(String url, int size) => bitmapFor(url, size);

  /// The animated image of every URL; without one, it fails, as with no
  /// network.
  ImageProvider Function(String url, int size)? animatedFor;

  @override
  ImageProvider animated(String url, int size) =>
      animatedFor?.call(url, size) ?? _NoNetwork(url);
}

/// An animated image that cannot be downloaded.
@immutable
class _NoNetwork extends ImageProvider<_NoNetwork> {
  const new(this.url);

  final String url;

  @override
  Future<_NoNetwork> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_NoNetwork key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(Future.error(Exception('no network')));

  @override
  bool operator ==(Object other) => other is _NoNetwork && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
