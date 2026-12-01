import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokemon_repository/pokemon_repository.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

/// The artwork square of the detail, in the loading skeleton and in the
/// loaded hero (spec, F2 and F7, A1; D32, D41).
///
/// The Pokéball waits in it while the detail and then the image load; the
/// Pokémon comes out of it as soon as the image is ready. The image is the
/// first of these that loads:
///
/// 1. the animated 3D model, only when the system reports a network and
///    "reduce motion" is off. It is kept in memory only, never on disk;
/// 2. the SVG illustration of the list card, from the image cache (on
///    Web, drawn by the browser from the service worker);
/// 3. the official artwork, from the image cache;
/// 4. the "Artwork unavailable" placeholder.
///
/// When a network comes back while it shows a still image, it tries the
/// animated model again and swaps it in if it loads.
///
/// The views give it one global key per page, so it is the same element in
/// loading and loaded, stacked or side by side, and the Pokéball does not
/// start over when the data arrives.
class PokemonDetailArtwork extends StatefulWidget {
  /// Without [pokemon], the detail is still loading: the Pokéball waits.
  const new({this.pokemon, super.key});

  final PokemonDetail? pokemon;

  /// The animated image for a URL, decoded at the given size in pixels where
  /// that saves memory. Kept in memory only. Tests replace it.
  @visibleForTesting
  static ImageProvider Function(String url, int decodeSize) animatedImageFor =
      _memoryImage;

  /// A still bitmap for a URL, through the image cache. Tests replace it.
  @visibleForTesting
  static ImageProvider Function(String url, int decodeSize) imageFor =
      _cachedImage;

  static ImageProvider _memoryImage(String url, int decodeSize) =>
      _resized(NetworkImage(url), decodeSize);

  static ImageProvider _cachedImage(String url, int decodeSize) => _resized(
    CachedNetworkImageProvider(url, cacheManager: pokemonImageCacheManager),
    decodeSize,
  );

  // On Web the browser decodes the image; resizing does not apply there.
  static ImageProvider _resized(ImageProvider image, int size) =>
      kIsWeb ? image : ResizeImage(image, width: size, height: size);

  @override
  State<PokemonDetailArtwork> createState() => _PokemonDetailArtworkState();
}

/// What the square shows once something has loaded.
sealed class _Shown {
  const new();
}

final class _Animated extends _Shown {
  const new(this.image);
  final ImageProvider image;
}

final class _Svg extends _Shown {
  const new(this.loader);
  final BytesLoader loader;
}

final class _Bitmap extends _Shown {
  const new(this.image);
  final ImageProvider image;
}

final class _Unavailable extends _Shown {
  const new();
}

class _PokemonDetailArtworkState extends State<PokemonDetailArtwork> {
  /// What is on screen; null while the Pokéball waits.
  _Shown? _shown;

  /// Bumped by every new load, so a load that finishes late is ignored.
  int _generation = 0;

  StreamSubscription<DeviceNetwork>? _networkChanges;
  late DeviceNetwork _network;

  /// Completes when the system has said whether there is a network.
  final _networkKnown = Completer<void>();
  bool _reduced = false;

  /// Whether the animation should be tried again once the load in progress
  /// ends: the network came back during it.
  bool _retryPending = false;

  /// The longest the artwork waits for the first answer about the network.
  /// [NetworkCubit] answers in at most 2 s; this only guards against one
  /// that never does.
  static const _networkWait = Duration(seconds: 3);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_networkChanges == null) {
      final network = context.read<NetworkCubit>();
      _network = network.state;
      if (_network != DeviceNetwork.unknown) _networkKnown.complete();
      _networkChanges = network.stream.listen(_onNetwork);
    }
    final reduced = AppMotion.reduced(context);
    final changed = reduced != _reduced;
    _reduced = reduced;
    if (_shown == null && _generation == 0) {
      _load();
    } else if (changed && _shown is _Animated) {
      // "Reduce motion" turned on: the still image replaces the animation,
      // which stays until it is ready, so the Pokéball does not come back.
      _showStill();
    } else if (changed && !reduced) {
      _tryAnimatedAgain();
    }
  }

  @override
  void didUpdateWidget(PokemonDetailArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pokemon?.id != widget.pokemon?.id ||
        oldWidget.pokemon?.animatedArtworkUrl !=
            widget.pokemon?.animatedArtworkUrl ||
        oldWidget.pokemon?.artworkUrl != widget.pokemon?.artworkUrl) {
      _load();
    }
  }

  void _onNetwork(DeviceNetwork network) {
    final cameBack =
        _network == DeviceNetwork.none && network == DeviceNetwork.available;
    _network = network;
    if (network != DeviceNetwork.unknown && !_networkKnown.isCompleted) {
      _networkKnown.complete();
    }
    if (cameBack) _tryAnimatedAgain();
  }

  bool get _mayAnimate => _network == DeviceNetwork.available && !_reduced;

  int get _decodeSize =>
      (PokemonDetailHeroFrame.artworkSize *
              MediaQuery.devicePixelRatioOf(context))
          .round();

  /// Loads the first image that works, from the top of the list.
  void _load() {
    final generation = ++_generation;
    final pokemon = widget.pokemon;
    setState(() => _shown = null);
    if (pokemon == null) return;
    final decodeSize = _decodeSize;
    unawaited(() async {
      final shown =
          await _animated(pokemon, decodeSize) ??
          await _still(pokemon, decodeSize);
      if (mounted && generation == _generation) {
        setState(() => _shown = shown);
        if (_retryPending) _tryAnimatedAgain();
      }
    }());
  }

  /// Replaces what is shown with the still image, once it is ready.
  void _showStill() {
    final generation = ++_generation;
    final pokemon = widget.pokemon;
    if (pokemon == null) return;
    final decodeSize = _decodeSize;
    unawaited(() async {
      final still = await _still(pokemon, decodeSize);
      if (mounted && generation == _generation) {
        setState(() => _shown = still);
      }
    }());
  }

  /// After the network comes back, or "reduce motion" turns off: the
  /// animation replaces the still image if it loads.
  void _tryAnimatedAgain() {
    final pokemon = widget.pokemon;
    if (pokemon == null || _shown is _Animated) return;
    // A load in progress tries again when it ends.
    _retryPending = _shown == null;
    if (_retryPending) return;
    final generation = _generation;
    final decodeSize = _decodeSize;
    unawaited(() async {
      final animated = await _animated(pokemon, decodeSize);
      if (animated != null && mounted && generation == _generation) {
        setState(() => _shown = animated);
      }
    }());
  }

  Future<_Shown?> _animated(PokemonDetail pokemon, int decodeSize) async {
    final url = pokemon.animatedArtworkUrl;
    if (url == null) return null;
    // Without a network, straight to the still image: wait for the answer.
    await _networkKnown.future.timeout(_networkWait, onTimeout: () {});
    if (!mounted || !_mayAnimate) return null;
    final image = PokemonDetailArtwork.animatedImageFor(url, decodeSize);
    final loaded = await _loads(image);
    // Checked again: "reduce motion" may have turned on during the download.
    return loaded && mounted && _mayAnimate ? _Animated(image) : null;
  }

  Future<_Shown> _still(PokemonDetail pokemon, int decodeSize) async {
    if (browserSvgImageFor case final browserSvg?) {
      // On Web the browser draws the SVG, as in the list (D43).
      final svg = browserSvg(pokemon.imageUrl, decodeSize);
      if (await _loads(svg)) return _Bitmap(svg);
    } else {
      final loader = svgLoaderFor(pokemon.imageUrl);
      try {
        await loader.loadBytes(mounted ? context : null);
        return _Svg(loader);
      } on Object {
        // No SVG, or no network for one never saved: the artwork.
      }
    }
    if (!mounted) return const _Unavailable();
    final artwork = pokemon.artworkUrl ?? pokemon.fallbackImageUrl;
    final image = PokemonDetailArtwork.imageFor(artwork, decodeSize);
    return await _loads(image) ? _Bitmap(image) : const _Unavailable();
  }

  /// Whether [image] delivers its first frame. The image cache keeps it, so
  /// the [Image] that shows it next does not load it again.
  Future<bool> _loads(ImageProvider image) {
    // The page may have closed while an earlier image was failing.
    if (!mounted) return Future.value(false);
    final done = Completer<bool>();
    final stream = image.resolve(createLocalImageConfiguration(context));
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      // The stream hands each listener its own copy of the frame, which the
      // listener must release; [Image] decodes and holds its own.
      (info, _) {
        info.dispose();
        if (!done.isCompleted) done.complete(true);
        stream.removeListener(listener);
      },
      onError: (_, _) {
        if (!done.isCompleted) done.complete(false);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  void dispose() {
    unawaited(_networkChanges?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = switch (_shown) {
      null => null,
      _Animated(:final image) || _Bitmap(:final image) => ExcludeSemantics(
        child: Image(image: image, gaplessPlayback: true),
      ),
      // A bitmap drawn once at the size of the square, as in the list
      // (D43); the size is given so it is not drawn at the SVG's own size
      // and then stretched.
      _Svg(:final loader) => ExcludeSemantics(
        child: SvgPicture(
          loader,
          width: PokemonDetailHeroFrame.artworkSize,
          height: PokemonDetailHeroFrame.artworkSize,
          renderingStrategy: RenderingStrategy.raster,
        ),
      ),
      _Unavailable() => ImageUnavailable(
        label: context.l10n.artworkUnavailable,
      ),
    };
    return PokeballReveal(
      size: PokemonDetailHeroFrame.artworkSize,
      silhouette: _shown is! _Unavailable,
      child: child,
    );
  }
}
