import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/app/image_cache.dart';

/// How many compiled SVGs stay in memory (`svg.cache`), set in `main`.
///
/// The default, 100, is about five pages of the list: scrolling back past
/// them read, parsed and compiled each SVG again. The cache keeps its
/// default byte limit (32 MB), which bounds the memory either way (D43).
abstract final class SvgCacheLimits {
  static const maxEntries = 500;
}

/// The loader of each remote SVG the app draws (list cards and the detail).
/// Tests replace it to load without a cache or a network.
BytesLoader Function(String url) svgLoaderFor = cachedSvgLoader;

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

/// An [SvgLoader] that reads the file from a [CacheManager].
///
/// A saved file is used even when it is past its `max-age` (GitHub sends 5
/// minutes), so an SVG already seen shows without a network; a stale one is
/// downloaded again in the background for the next time, as
/// `cached_network_image` does. Only an SVG never saved waits for the
/// network. A failed download, including a 404, fails the load: `SvgPicture`
/// then shows its error builder.
class CachedSvgLoader extends SvgLoader<Uint8List> {
  /// Loads [url] through [cacheManager].
  const new(this.url, {required this.cacheManager});

  /// The address of the SVG.
  final String url;

  /// Where the file is kept.
  final BaseCacheManager cacheManager;

  @override
  Future<Uint8List?> prepareMessage(BuildContext? context) async {
    final saved = await cacheManager.getFileFromCache(url);
    if (saved == null) {
      return await (await cacheManager.downloadFile(url)).file.readAsBytes();
    }
    if (saved.validTill.isBefore(DateTime.now())) {
      // Best effort: without a network the saved copy stays.
      unawaited(cacheManager.downloadFile(url).then((_) {}, onError: (_) {}));
    }
    return await saved.file.readAsBytes();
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

  // `SvgPicture` reloads when its loader changes: equal loaders for the same
  // SVG keep a card that rebuilds (hover, focus) from asking again.
  @override
  bool operator ==(Object other) =>
      other is CachedSvgLoader &&
      other.url == url &&
      other.cacheManager == cacheManager;

  @override
  int get hashCode => Object.hash(url, cacheManager);
}
