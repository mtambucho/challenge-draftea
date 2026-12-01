import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:pokedex/app/browser_svg/rasterize_svg_stub.dart'
    if (dart.library.js_interop) 'package:pokedex/app/browser_svg/rasterize_svg_web.dart';

/// On Web, the image of a remote SVG drawn by the browser; null on iOS and
/// Android, where `flutter_svg` compiles it in an isolate. Tests replace it.
///
/// On Web `flutter_svg` has no isolate: it parses every SVG on the UI
/// thread, 1.4 to 6 ms each, so a row of cards entering the screen took a
/// whole frame. The browser parses and draws it natively, in about 1 ms
/// (decision D43).
ImageProvider Function(String url, int size)? browserSvgImageFor = kIsWeb
    ? BrowserSvgImage.new
    : null;

/// A remote SVG drawn by the browser into a bitmap whose longest side is
/// [size] pixels.
///
/// The download goes through the browser, so the service worker keeps the
/// SVG for offline use (decision D38). The drawing, which runs on the UI
/// thread, goes one per frame, newest first (see `FramePacedQueue`); an
/// image asked for again while its drawing waits goes next. A download that
/// fails, a 404 included, or a drawing that takes over 2 s fails the image.
///
/// Its natural size is [size] pixels at scale 1: show it with a width and
/// height, as the views do.
@immutable
class BrowserSvgImage extends ImageProvider<BrowserSvgImage> {
  const new(this.url, this.size);

  final String url;

  /// Longest side of the bitmap, in pixels.
  final int size;

  @override
  Future<BrowserSvgImage> obtainKey(ImageConfiguration configuration) {
    // Called on every resolve, also when the image cache already holds a
    // pending load: a card back on screen moves its drawing to the front.
    promoteSvg(url, size);
    return SynchronousFuture(this);
  }

  @override
  ImageStreamCompleter loadImage(
    BrowserSvgImage key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      _load(key),
      informationCollector: () => [
        DiagnosticsProperty<BrowserSvgImage>('Image provider', this),
      ],
    );
  }

  Future<ImageInfo> _load(BrowserSvgImage key) async {
    try {
      return ImageInfo(image: await rasterizeSvg(key.url, key.size));
    } on Object {
      // Failed streams stay pending in ImageCache unless the provider
      // evicts them. A later resolve must be able to retry the download.
      PaintingBinding.instance.imageCache.evict(key);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is BrowserSvgImage && other.url == url && other.size == size;

  @override
  int get hashCode => Object.hash(url, size);

  @override
  String toString() =>
      '${objectRuntimeType(this, 'BrowserSvgImage')}'
      '("$url", size: $size)';
}
