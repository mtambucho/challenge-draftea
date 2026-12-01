import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:pokedex/app/images/frame_paced_queue.dart';
import 'package:web/web.dart' as web;

/// Drawing an SVG runs on the browser's main thread, which is also the UI
/// thread: one per frame, never a row at once.
final _drawing = FramePacedQueue();

/// The longest a drawing may take. Past it the image fails, so its card
/// shows the artwork, and the next drawing runs.
const _drawingTimeout = Duration(seconds: 2);

/// Downloads the SVG at [url] and has the browser draw it into a bitmap
/// whose longest side is [size] pixels, keeping its proportions.
///
/// The downloads run in parallel; only the drawing waits its turn.
Future<ui.Image> rasterizeSvg(String url, int size) async {
  final response = await web.window.fetch(url.toJS).toDart;
  if (!response.ok) {
    throw StateError('The SVG at $url answered ${response.status}.');
  }
  final bytes = await response.arrayBuffer().toDart;
  // An object URL is same-origin, so the canvas is never tainted; the type
  // is set because an image element only draws an SVG served as one.
  final blob = web.Blob(
    [bytes].toJS,
    web.BlobPropertyBag(type: 'image/svg+xml'),
  );
  return await _drawing.run(
    (url, size),
    () => _draw(blob, size),
    timeout: _drawingTimeout,
    onDiscard: (image) => image.dispose(),
  );
}

/// The image of [url] at [size] was asked for again: its drawing, if it is
/// still waiting, goes next.
void promoteSvg(String url, int size) => _drawing.promote((url, size));

Future<ui.Image> _draw(web.Blob blob, int size) async {
  final source = web.URL.createObjectURL(blob);
  try {
    final element = web.HTMLImageElement()
      ..decoding = 'async'
      ..src = source;
    await element.decode().toDart;
    final longest = math.max(element.naturalWidth, element.naturalHeight);
    // An SVG without its own size is drawn square.
    final scale = longest > 0 ? size / longest : 1.0;
    final width = longest > 0 ? element.naturalWidth * scale : size;
    final height = longest > 0 ? element.naturalHeight * scale : size;
    final bitmap = await _bitmapOf(
      element,
      math.max(1, width.round()),
      math.max(1, height.round()),
    );
    try {
      // The engine takes ownership of the bitmap.
      return await ui_web.createImageFromImageBitmap(bitmap);
    } on Object {
      bitmap.close();
      rethrow;
    }
  } finally {
    web.URL.revokeObjectURL(source);
  }
}

/// [element] drawn into a bitmap of [width] by [height] pixels.
///
/// The browser resizes it while it creates the bitmap, off the Dart code,
/// where it can (Chrome). Browsers that do not resize an SVG image that way
/// get it drawn on a canvas first, which they all support.
Future<web.ImageBitmap> _bitmapOf(
  web.HTMLImageElement element,
  int width,
  int height,
) async {
  // The engine expects premultiplied alpha.
  try {
    return await web.window
        .createImageBitmap(
          element,
          web.ImageBitmapOptions(
            resizeWidth: width,
            resizeHeight: height,
            resizeQuality: 'high',
            premultiplyAlpha: 'premultiply',
          ),
        )
        .toDart;
  } on Object {
    final canvas = web.HTMLCanvasElement()
      ..width = width
      ..height = height;
    (canvas.getContext('2d')! as web.CanvasRenderingContext2D).drawImage(
      element,
      0,
      0,
      width,
      height,
    );
    return await web.window
        .createImageBitmap(
          canvas,
          web.ImageBitmapOptions(premultiplyAlpha: 'premultiply'),
        )
        .toDart;
  }
}
