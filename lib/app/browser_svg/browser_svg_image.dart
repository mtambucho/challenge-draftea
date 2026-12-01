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
/// thread, goes one per frame (see `FramePacedQueue`). A download that
/// fails, a 404 included, fails the image.
@immutable
class BrowserSvgImage extends ImageProvider<BrowserSvgImage> {
  const new(this.url, this.size);

  final String url;

  /// Longest side of the bitmap, in pixels.
  final int size;

  @override
  Future<BrowserSvgImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    BrowserSvgImage key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      rasterizeSvg(key.url, key.size).then((image) => ImageInfo(image: image)),
      informationCollector: () => [
        DiagnosticsProperty<BrowserSvgImage>('Image provider', this),
      ],
    );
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
