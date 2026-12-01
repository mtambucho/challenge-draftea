import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:pokedex/app/images/pokemon_images.dart';

import '../flutter_test_config.dart';

/// The [PokemonImages] of widget tests: every image is the local
/// [TestBitmap], so nothing reaches the image cache or the network. A test
/// replaces it when it cares about the image.
class TestPokemonImages extends PokemonImages {
  new({super.cacheManager});

  /// The image of every URL.
  ImageProvider Function(String url, int size) bitmapFor = (url, _) =>
      TestBitmap(url);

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
