import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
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
/// The Pokéball waits in it while the detail and then the image load; the
/// Pokémon comes out of it as soon as an image is ready. The image is the
/// first of these that loads: the animated 3D model, the official artwork
/// (from the detail, or by id), or the "Artwork unavailable" placeholder.
/// Without a network the animated model fails at once and the saved
/// artwork comes out.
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
  /// The images to try, in order.
  List<ImageProvider> _candidates = const [];

  /// The candidate being loaded or shown.
  int _index = 0;
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    // The stream hands each listener its own copy of the frame, which the
    // listener must release; [Image] decodes and holds its own. Only the
    // first frame matters: an animated image keeps sending them.
    (info, _) {
      info.dispose();
      _stopListening();
      _saveArtwork();
      _settle(ready: true);
    },
    onError: (_, _) {
      _stopListening();
      _tryNext();
    },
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

  /// Starts with the first image of the Pokémon, unless those are the
  /// images already loading or shown.
  void _load() {
    final pokemon = widget.pokemon;
    final images = context.read<PokemonImages>();
    final size =
        (PokemonDetailHeroFrame.artworkSize *
                MediaQuery.devicePixelRatioOf(context))
            .round();
    final next = [
      if (pokemon?.animatedArtworkUrl case final url?)
        images.animated(url, size),
      if (pokemon != null)
        images.bitmap(pokemon.artworkUrl ?? pokemon.fallbackImageUrl, size),
    ];
    if (listEquals(next, _candidates)) return;
    _stopListening();
    _candidates = next;
    _index = -1;
    _ready = false;
    _failed = false;
    _tryNext();
  }

  /// Loads the next candidate, or settles on the placeholder when there is
  /// none left.
  void _tryNext() {
    _index++;
    if (_index >= _candidates.length) {
      if (_candidates.isNotEmpty) _settle(failed: true);
      return;
    }
    _stream = _candidates[_index].resolve(
      createLocalImageConfiguration(context),
    )..addListener(_listener);
  }

  /// When the animated model is shown, downloads the official artwork too,
  /// so the image cache has it for the next visit without a network.
  void _saveArtwork() {
    if (mounted && _index < _candidates.length - 1) {
      unawaited(precacheImage(_candidates.last, context));
    }
  }

  void _stopListening() {
    _stream?.removeListener(_listener);
    _stream = null;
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
    _stopListening();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PokeballReveal(
    size: PokemonDetailHeroFrame.artworkSize,
    silhouette: !_failed,
    child: _failed
        ? ImageUnavailable(label: context.l10n.artworkUnavailable)
        : _ready
        ? ExcludeSemantics(
            child: Image(image: _candidates[_index], gaplessPlayback: true),
          )
        : null,
  );
}
