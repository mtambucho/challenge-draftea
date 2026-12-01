import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_artwork_state.dart';

/// Chooses the image of the artwork square of the detail (spec, F2;
/// decisions D40 and D41). It is the first of these that loads:
///
/// 1. the animated 3D model, only when the system reports a network and
///    "reduce motion" is off;
/// 2. the SVG illustration of the list card, which is already saved;
/// 3. the official artwork;
/// 4. the "Artwork unavailable" placeholder.
///
/// When a network comes back, or "reduce motion" turns off, while a still
/// image is shown, it tries the animated model again and swaps it in if it
/// loads. When "reduce motion" turns on, the still image replaces the
/// animation.
///
/// The view tells it what it cannot know by itself: the Pokémon
/// ([show]), the network ([networkChanged]) and "reduce motion"
/// ([reducedMotionChanged]).
class PokemonArtworkCubit extends Cubit<PokemonArtworkState> {
  new({required this._images, this.networkWait = defaultNetworkWait})
    : super(const PokemonArtworkLoading());

  /// The longest the artwork waits for the first answer about the network.
  /// `NetworkCubit` answers in at most 2 s; this only guards against one
  /// that never does.
  static const defaultNetworkWait = Duration(seconds: 3);

  final PokemonImages _images;

  /// See [defaultNetworkWait].
  final Duration networkWait;

  PokemonDetail? _pokemon;
  int _decodeSize = 0;

  /// Bumped by every new load, so a load that finishes late is ignored.
  int _generation = 0;

  DeviceNetwork _network = DeviceNetwork.unknown;

  /// Completes when the system has said whether there is a network.
  final _networkKnown = Completer<void>();
  bool _reduced = false;

  /// Whether the animation should be tried again once the load in progress
  /// ends: the network came back during it.
  bool _retryPending = false;

  bool get _mayAnimate => _network == DeviceNetwork.available && !_reduced;

  /// Loads the first image of [pokemon] that works, decoded at
  /// [decodeSize] pixels. Without a [pokemon] the detail is still loading
  /// and the Pokéball waits.
  void show(PokemonDetail? pokemon, {required int decodeSize}) {
    if (isClosed) return;
    final generation = ++_generation;
    _pokemon = pokemon;
    _decodeSize = decodeSize;
    emit(const PokemonArtworkLoading());
    if (pokemon == null) return;
    unawaited(() async {
      final shown = await _animated(pokemon) ?? await _still(pokemon);
      if (isClosed || generation != _generation) return;
      emit(shown);
      if (_retryPending) _tryAnimatedAgain();
    }());
  }

  /// The network the system reports. Coming back from none tries the
  /// animated model again.
  void networkChanged(DeviceNetwork network) {
    final cameBack =
        _network == DeviceNetwork.none && network == DeviceNetwork.available;
    _network = network;
    if (network != DeviceNetwork.unknown && !_networkKnown.isCompleted) {
      _networkKnown.complete();
    }
    if (cameBack) _tryAnimatedAgain();
  }

  /// Whether the system asks for reduced motion.
  void reducedMotionChanged({required bool reduced}) {
    if (reduced == _reduced) return;
    _reduced = reduced;
    if (state is PokemonArtworkAnimated) {
      // The still image replaces the animation, which stays until it is
      // ready, so the Pokéball does not come back.
      _showStill();
    } else if (!reduced) {
      _tryAnimatedAgain();
    }
  }

  /// Replaces what is shown with the still image, once it is ready.
  void _showStill() {
    final pokemon = _pokemon;
    if (pokemon == null || isClosed) return;
    final generation = ++_generation;
    unawaited(() async {
      final still = await _still(pokemon);
      if (!isClosed && generation == _generation) emit(still);
    }());
  }

  /// The animation replaces the still image if it loads.
  void _tryAnimatedAgain() {
    final pokemon = _pokemon;
    if (pokemon == null || isClosed || state is PokemonArtworkAnimated) return;
    // A load in progress tries again when it ends.
    _retryPending = state is PokemonArtworkLoading;
    if (_retryPending) return;
    final generation = _generation;
    unawaited(() async {
      final animated = await _animated(pokemon);
      if (animated != null && !isClosed && generation == _generation) {
        emit(animated);
      }
    }());
  }

  Future<PokemonArtworkState?> _animated(PokemonDetail pokemon) async {
    final url = pokemon.animatedArtworkUrl;
    if (url == null) return null;
    // Without a network, straight to the still image: wait for the answer.
    await _networkKnown.future.timeout(networkWait, onTimeout: () {});
    if (isClosed || !_mayAnimate) return null;
    final loaded = await _images.loadsAnimated(url, _decodeSize);
    // Checked again: "reduce motion" may have turned on during the download.
    return loaded && _mayAnimate ? PokemonArtworkAnimated(url) : null;
  }

  Future<PokemonArtworkState> _still(PokemonDetail pokemon) async {
    if (await _images.loadsSvg(pokemon.imageUrl, _decodeSize)) {
      return PokemonArtworkIllustration(pokemon.imageUrl);
    }
    // The page may have closed while the SVG was failing.
    if (isClosed) return const PokemonArtworkUnavailable();
    final artwork = pokemon.artworkUrl ?? pokemon.fallbackImageUrl;
    return await _images.loadsBitmap(artwork, _decodeSize)
        ? PokemonArtworkBitmap(artwork)
        : const PokemonArtworkUnavailable();
  }
}
