import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Runs before every test file: draws the local bitmap that list cards and
/// the detail show in tests instead of going to the image cache and the
/// network (see `TestPokemonImages`).
///
/// It is drawn here, once, because decoding an image runs outside the fake
/// clock of widget tests. Tests then get it at once.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawPaint(ui.Paint());
  TestBitmap.pixel = await recorder.endRecording().toImage(1, 1);
  await testMain();
}

/// A bitmap that is ready at once: one pixel drawn before the tests start.
@immutable
class TestBitmap extends ImageProvider<TestBitmap> {
  const new(this.url);

  static late ui.Image pixel;

  final String url;

  @override
  Future<TestBitmap> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(TestBitmap key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: pixel.clone())),
      );

  @override
  bool operator ==(Object other) => other is TestBitmap && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
