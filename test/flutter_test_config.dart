import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Runs before every test file: compiles the local SVG that list cards and
/// the detail draw in tests instead of going to the image cache and the
/// network (see `TestPokemonImages`).
///
/// The SVG is compiled here, once, because compiling runs in an isolate,
/// which the fake clock of widget tests does not wait for. Tests then get
/// it at once.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestSvg.bytes = await const SvgStringLoader(TestSvg.source).loadBytes(null);
  await testMain();
}

/// A loader that hands over the precompiled test SVG at once.
class TestSvg extends BytesLoader {
  const new(this.url);

  /// What the test SVG draws: a yellow square.
  static const source =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"> '
      '<rect width="10" height="10" fill="#ffcc00"/></svg>';

  static late ByteData bytes;

  final String url;

  @override
  Future<ByteData> loadBytes(BuildContext? context) => SynchronousFuture(bytes);

  @override
  Object cacheKey(BuildContext? context) => url;

  @override
  bool operator ==(Object other) => other is TestSvg && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
