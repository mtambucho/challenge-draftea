import 'dart:ui' as ui;

/// Only the browser draws SVGs into bitmaps; elsewhere `flutter_svg` does.
Future<ui.Image> rasterizeSvg(String url, int size) =>
    Future.error(UnsupportedError('SVGs are drawn by the browser only on Web'));

/// Nothing waits to be drawn off Web.
void promoteSvg(String url, int size) {}
