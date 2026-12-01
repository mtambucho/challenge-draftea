import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/cubit/pokemon_artwork_cubit.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokemon_repository/pokemon_repository.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

/// The artwork square of the detail, in the loading skeleton and in the
/// loaded hero (spec, F2 and F7, A1; D32, D41).
///
/// The Pokéball waits in it while the detail and then the image load; the
/// Pokémon comes out of it as soon as the image is ready. Which image that
/// is, the [PokemonArtworkCubit] of the page decides: this widget tells it
/// the Pokémon, the network and "reduce motion", and draws its state.
///
/// The views give it one global key per page, so it is the same element in
/// loading and loaded, stacked or side by side, and the Pokéball does not
/// start over when the data arrives.
class PokemonDetailArtwork extends StatefulWidget {
  /// Without [pokemon], the detail is still loading: the Pokéball waits.
  const new({this.pokemon, super.key});

  final PokemonDetail? pokemon;

  @override
  State<PokemonDetailArtwork> createState() => _PokemonDetailArtworkState();
}

class _PokemonDetailArtworkState extends State<PokemonDetailArtwork> {
  late final PokemonArtworkCubit _artwork = context.read<PokemonArtworkCubit>();
  bool _started = false;

  int get _decodeSize =>
      (PokemonDetailHeroFrame.artworkSize *
              MediaQuery.devicePixelRatioOf(context))
          .round();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _artwork.networkChanged(context.read<NetworkCubit>().state);
    }
    _artwork.reducedMotionChanged(reduced: AppMotion.reduced(context));
    if (!_started) {
      _started = true;
      _artwork.show(widget.pokemon, decodeSize: _decodeSize);
    }
  }

  @override
  void didUpdateWidget(PokemonDetailArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pokemon?.id != widget.pokemon?.id ||
        oldWidget.pokemon?.animatedArtworkUrl !=
            widget.pokemon?.animatedArtworkUrl ||
        oldWidget.pokemon?.artworkUrl != widget.pokemon?.artworkUrl) {
      _artwork.show(widget.pokemon, decodeSize: _decodeSize);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PokemonArtworkCubit>().state;
    final images = context.read<PokemonImages>();
    final size = _decodeSize;
    final child = switch (state) {
      PokemonArtworkLoading() => null,
      PokemonArtworkAnimated(:final url) => _image(images.animated(url, size)),
      PokemonArtworkBitmap(:final url) => _image(images.bitmap(url, size)),
      PokemonArtworkIllustration(:final url) =>
        // On Web the browser draws the SVG, as in the list (D43).
        switch (images.browserSvg(url, size)) {
          final image? => _image(image),
          // A bitmap drawn once at the size of the square, as in the list
          // (D43); the size is given so it is not drawn at the SVG's own
          // size and then stretched.
          null => ExcludeSemantics(
            child: SvgPicture(
              images.svgLoader(url),
              width: PokemonDetailHeroFrame.artworkSize,
              height: PokemonDetailHeroFrame.artworkSize,
              renderingStrategy: RenderingStrategy.raster,
            ),
          ),
        },
      PokemonArtworkUnavailable() => ImageUnavailable(
        label: context.l10n.artworkUnavailable,
      ),
    };
    return BlocListener<NetworkCubit, DeviceNetwork>(
      listener: (context, network) => _artwork.networkChanged(network),
      child: PokeballReveal(
        size: PokemonDetailHeroFrame.artworkSize,
        silhouette: state is! PokemonArtworkUnavailable,
        child: child,
      ),
    );
  }

  Widget _image(ImageProvider image) =>
      ExcludeSemantics(child: Image(image: image, gaplessPlayback: true));
}
