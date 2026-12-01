import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/app/images/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/images/cached_svg_loader.dart';
import 'package:pokedex/app/images/image_cache.dart';

/// Where every remote Pokémon image of the app comes from, and how it is
/// kept: the single place that knows the image cache and what changes
/// between Web and the phones (spec, F3 and F6; decisions D18, D40, D41 and
/// D43).
///
/// `main` creates it once and provides it; the widgets ask it for the image
/// to draw and the artwork Cubit asks it whether an image loads. Tests
/// provide their own.
class PokemonImages {
  /// Creates the images over [cacheManager], the disk cache of iOS and
  /// Android; without one, nothing is kept by the app.
  ///
  /// With [drawsSvgInBrowser] the browser draws the SVGs instead of
  /// `flutter_svg`; with [decodesAtDisplaySize] bitmaps are decoded at the
  /// size they are shown. Both default to the running platform.
  const new({
    this.cacheManager,
    this.drawsSvgInBrowser = kIsWeb,
    this.decodesAtDisplaySize = !kIsWeb,
  });

  /// The images of the running platform: through a disk cache on iOS and
  /// Android; on Web the browser fetches them and the service worker keeps
  /// the ones already seen (decision D38).
  factory platform() => PokemonImages(
    cacheManager: kIsWeb ? null : createPokemonImageCacheManager(),
  );

  /// The disk cache of still images, or null when the app keeps none (Web).
  final BaseCacheManager? cacheManager;

  /// Whether the browser draws the SVGs (Web, D43).
  final bool drawsSvgInBrowser;

  /// Whether bitmaps are decoded at the size they are shown (spec, F6). On
  /// Web the browser decodes the image and resizing does not apply.
  final bool decodesAtDisplaySize;

  /// The SVG at [url] drawn by the browser into a bitmap of [size] pixels,
  /// or null where `flutter_svg` draws it instead: see [svgLoader].
  ImageProvider? browserSvg(String url, int size) =>
      drawsSvgInBrowser ? BrowserSvgImage(url, size) : null;

  /// The loader of the SVG at [url] for `flutter_svg`: through the image
  /// cache, so an SVG already seen shows without a network (D40).
  BytesLoader svgLoader(String url) => switch (cacheManager) {
    final cacheManager? => CachedSvgLoader(url, cacheManager: cacheManager),
    null => SvgNetworkLoader(url),
  };

  /// The still bitmap at [url], through the image cache.
  ImageProvider bitmap(String url, int size) => _resized(
    CachedNetworkImageProvider(url, cacheManager: cacheManager),
    size,
  );

  /// The animated image at [url]. Kept in memory only, never on disk (D41).
  ImageProvider animated(String url, int size) =>
      _resized(NetworkImage(url), size);

  /// Whether the animated image at [url] delivers its first frame.
  Future<bool> loadsAnimated(String url, int size) =>
      _loads(animated(url, size));

  /// Whether the still bitmap at [url] loads.
  Future<bool> loadsBitmap(String url, int size) => _loads(bitmap(url, size));

  /// Whether the SVG at [url] loads, drawn by the browser or by
  /// `flutter_svg`. It fails for an SVG that does not exist and for one
  /// never saved when there is no network.
  Future<bool> loadsSvg(String url, int size) async {
    if (browserSvg(url, size) case final image?) return await _loads(image);
    try {
      await svgLoader(url).loadBytes(null);
      return true;
    } on Object {
      return false;
    }
  }

  ImageProvider _resized(ImageProvider image, int size) => decodesAtDisplaySize
      ? ResizeImage(image, width: size, height: size)
      : image;

  /// Whether [image] delivers its first frame. The image cache keeps it, so
  /// the widget that shows it next does not load it again.
  static Future<bool> _loads(ImageProvider image) {
    final done = Completer<bool>();
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      // The stream hands each listener its own copy of the frame, which the
      // listener must release; the widget decodes and holds its own.
      (info, _) {
        info.dispose();
        if (!done.isCompleted) done.complete(true);
        stream.removeListener(listener);
      },
      onError: (_, _) {
        if (!done.isCompleted) done.complete(false);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return done.future;
  }
}
