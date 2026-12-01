import 'dart:async';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_list_image.dart';

/// Runs before every test file: the list cards draw a local SVG instead of
/// going to the image cache and the network. Tests of the loader itself
/// replace it again.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  PokemonListImage.svgLoaderFor = (_) => const SvgStringLoader(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 10"/>',
  );
  await testMain();
}
