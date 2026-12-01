import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui_web' as ui_web;

import 'package:pokedex/app/frame_paced_queue.dart';
import 'package:web/web.dart' as web;

/// Drawing an SVG runs on the browser's main thread, which is also the UI
/// thread: one per frame, never a row at once.
final _drawing = FramePacedQueue();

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
  // An object URL is same-origin, so the bitmap is never tainted; the type
  // is set because an image element only draws an SVG served as one.
  final blob = web.Blob(
    [bytes].toJS,
    web.BlobPropertyBag(type: 'image/svg+xml'),
  );
  return await _drawing.run(() => _draw(blob, size));
}

Future<ui.Image> _draw(web.Blob blob, int size) async {
  final source = web.URL.createObjectURL(blob);
  try {
    final element = web.HTMLImageElement()
      ..decoding = 'async'
      ..src = source;
    await element.decode().toDart;
    final width = element.naturalWidth;
    final height = element.naturalHeight;
    final longest = math.max(width, height);
    // An SVG without its own size is drawn square.
    final scale = longest > 0 ? size / longest : 1.0;
    final bitmap = await web.window
        .createImageBitmap(
          element,
          web.ImageBitmapOptions(
            resizeWidth: math.max(
              1,
              (longest > 0 ? width * scale : size).round(),
            ),
            resizeHeight: math.max(
              1,
              (longest > 0 ? height * scale : size).round(),
            ),
            resizeQuality: 'high',
            premultiplyAlpha: 'premultiply',
          ),
        )
        .toDart;
    // The engine takes ownership of the bitmap.
    return await ui_web.createImageFromImageBitmap(bitmap);
  } finally {
    web.URL.revokeObjectURL(source);
  }
}
