import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The artwork square of the detail, in the loading skeleton and in the
/// loaded hero (spec, F2 and F7, A1; D32, D46).
///
/// The Pokéball waits in it while the detail and then the official artwork
/// load; the Pokémon comes out of it as soon as the image is ready, or the
/// "Artwork unavailable" placeholder if it does not load.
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
  ImageProvider? _image;
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    // The stream hands each listener its own copy of the frame, which the
    // listener must release; [Image] decodes and holds its own.
    (info, _) {
      info.dispose();
      _settle(ready: true);
    },
    onError: (_, _) => _settle(failed: true),
  );
  bool _ready = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(PokemonDetailArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  /// Starts loading the artwork of the Pokémon, unless it is the image
  /// already loading or shown.
  void _load() {
    final pokemon = widget.pokemon;
    final size =
        (PokemonDetailHeroFrame.artworkSize *
                MediaQuery.devicePixelRatioOf(context))
            .round();
    final next = pokemon == null
        ? null
        : context.read<PokemonImages>().bitmap(
            pokemon.artworkUrl ?? pokemon.fallbackImageUrl,
            size,
          );
    if (next == _image) return;
    _stream?.removeListener(_listener);
    _image = next;
    _ready = false;
    _failed = false;
    _stream = next?.resolve(createLocalImageConfiguration(context))
      ?..addListener(_listener);
  }

  void _settle({bool ready = false, bool failed = false}) {
    if (!mounted || (_ready == ready && _failed == failed)) return;
    setState(() {
      _ready = ready;
      _failed = failed;
    });
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PokeballReveal(
    size: PokemonDetailHeroFrame.artworkSize,
    silhouette: !_failed,
    child: switch (_image) {
      _ when _failed => ImageUnavailable(
        label: context.l10n.artworkUnavailable,
      ),
      final image? when _ready => ExcludeSemantics(
        child: Image(image: image, gaplessPlayback: true),
      ),
      _ => null,
    },
  );
}
