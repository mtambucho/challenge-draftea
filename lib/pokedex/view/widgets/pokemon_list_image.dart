import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/design_system/design_system.dart';

/// The image of a list card: the official artwork, through the image cache,
/// or a placeholder when it does not load. Decorative: the card already
/// names the Pokémon.
///
/// The image is downloaded when the card is built, that is, when it enters
/// the screen (the grid is lazy), and decoded at the size it is shown.
class PokemonListImage extends StatelessWidget {
  const new({required this.url, super.key});

  /// The official artwork.
  final String url;

  /// Side of the square the image is drawn in.
  static const double size = 120;
  static const double _placeholderIconSize = 40;

  @override
  Widget build(BuildContext context) {
    final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox.square(
      dimension: size,
      child: Image(
        image: context.read<PokemonImages>().bitmap(url, pixels),
        excludeFromSemantics: true,
        // Rests on the labels: a wide Pokémon leaves the number above it free.
        alignment: Alignment.bottomCenter,
        errorBuilder: (context, error, stackTrace) => Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            size: _placeholderIconSize,
            color: context.palette.textTertiary,
          ),
        ),
      ),
    );
  }
}
