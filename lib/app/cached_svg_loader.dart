import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/app/image_cache.dart';

/// The loader of a remote SVG: through the image cache on iOS and Android,
/// so an SVG already seen shows without a network (spec, F3; decision D18).
///
/// `cached_network_image` only draws bitmaps, so the SVG goes through the
/// same [CacheManager] by hand. On Web the browser fetches it and the
/// service worker keeps it (decision D38).
BytesLoader cachedSvgLoader(String url) {
  final cacheManager = pokemonImageCacheManager;
  return kIsWeb || cacheManager == null
      ? SvgNetworkLoader(url)
      : CachedSvgLoader(url, cacheManager: cacheManager);
}

/// An [SvgLoader] that reads the file from a [CacheManager], which downloads
/// it the first time. A failed download, including a 404, fails the load:
/// `SvgPicture` then shows its error builder.
class CachedSvgLoader extends SvgLoader<Uint8List> {
  /// Loads [url] through [cacheManager].
  const new(this.url, {required this.cacheManager});

  /// The address of the SVG.
  final String url;

  /// Where the file is kept.
  final BaseCacheManager cacheManager;

  @override
  Future<Uint8List?> prepareMessage(BuildContext? context) async {
    final file = await cacheManager.getSingleFile(url);
    return await file.readAsBytes();
  }

  // The cache manager holds futures and platform channels: the SVG is
  // parsed in the isolate, the loader is not sent there.
  @override
  bool get provideSvgInIsolate => false;

  @override
  String provideSvg(Uint8List? message) =>
      utf8.decode(message ?? Uint8List(0), allowMalformed: true);

  @override
  SvgCacheKey cacheKey(BuildContext? context) =>
      SvgCacheKey(keyData: url, theme: getTheme(context), colorMapper: null);
}
