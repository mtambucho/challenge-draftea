import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The hero above the content in the stacked detail (`V2_Detail`): gradient,
/// giant number and the artwork overlapping the top edge of the sheet.
class PokemonDetailHero extends StatelessWidget {
  const new({required this.pokemon, this.artworkKey, super.key});
  final PokemonDetail pokemon;

  /// Keeps the artwork slot the same element from loading to loaded, so the
  /// waiting Pokéball does not start over (see [PokemonDetailArtwork]).
  final Key? artworkKey;

  @override
  Widget build(BuildContext context) => PokemonDetailHeroFrame(
    background: _HeroGradient(
      pokemon: pokemon,
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    number: _HeroNumber(pokemon: pokemon),
    artwork: PokemonDetailArtwork(
      key: artworkKey,
      loaded: true,
      artworkUrl: pokemon.artworkUrl,
    ),
  );
}

/// The hero pane beside the content in the side-by-side detail
/// (`V2_DetailLandscape`): full height, with the artwork centred and scaled
/// down to fit the pane.
class PokemonDetailSideHero extends StatelessWidget {
  const new({required this.pokemon, this.artworkKey, super.key});
  final PokemonDetail pokemon;

  /// See [PokemonDetailHero.artworkKey].
  final Key? artworkKey;

  // `heroGradient.landscape` in design/tokens.json: the phone stops at 160°.
  static const _begin = Alignment(-0.34, -0.94);
  static const _end = Alignment(0.34, 0.94);

  @override
  Widget build(BuildContext context) => PokemonDetailSideHeroFrame(
    background: _HeroGradient(pokemon: pokemon, begin: _begin, end: _end),
    number: _HeroNumber(pokemon: pokemon),
    artwork: PokemonDetailArtwork(
      key: artworkKey,
      loaded: true,
      artworkUrl: pokemon.artworkUrl,
    ),
  );
}

/// Geometry of the stacked hero, shared by the loaded detail and its
/// skeleton, so the Pokéball waits in the same place whether the data has
/// arrived or not, and the content does not move when it does (D33).
class PokemonDetailHeroFrame extends StatelessWidget {
  const new({
    required this.background,
    required this.artwork,
    this.number,
    super.key,
  });

  final Widget background;
  final Widget? number;

  /// The [PokemonDetailArtwork], [artworkSize] square.
  final Widget artwork;

  static const double height = 392;
  static const double artworkSize = 276;
  static const double _gradientHeight = 360;
  static const double _artworkTop = 116;
  static const double _numberTop = 52;
  static const double _numberRight = -18;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: _gradientHeight,
          child: background,
        ),
        if (number case final number?)
          Positioned(top: _numberTop, right: _numberRight, child: number),
        // The sheet rises 32 dp into the hero; artwork paints above its edge.
        Positioned(
          top: _gradientHeight - AppSpacing.xxxl,
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.palette.surface1,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
            ),
          ),
        ),
        Positioned(
          top: _artworkTop,
          left: 0,
          right: 0,
          height: artworkSize,
          child: Center(child: artwork),
        ),
      ],
    ),
  );
}

/// Geometry of the side-by-side hero pane, shared by the loaded detail and
/// its skeleton (see [PokemonDetailHeroFrame]).
class PokemonDetailSideHeroFrame extends StatelessWidget {
  const new({
    required this.background,
    required this.artwork,
    this.number,
    super.key,
  });

  final Widget background;
  final Widget? number;

  /// The [PokemonDetailArtwork], scaled down to fit.
  final Widget artwork;

  // The giant number sits low on the left and bleeds off the bottom edge.
  static const double _numberBottom = -28;

  // Room kept clear above and below the artwork for the back button.
  static const double _artworkClearance =
      AppSizes.minTouchTarget + AppSpacing.md;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      background,
      if (number case final number?)
        Positioned(left: AppSpacing.lg, bottom: _numberBottom, child: number),
      // Scales the artwork down, never up, so a short window or a narrow
      // pane never cuts it or its "Artwork unavailable" label.
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxxl,
          vertical: _artworkClearance,
        ),
        child: Center(
          child: FittedBox(fit: BoxFit.scaleDown, child: artwork),
        ),
      ),
    ],
  );
}

class _HeroGradient extends StatelessWidget {
  const new({required this.pokemon, required this.begin, required this.end});
  final PokemonDetail pokemon;
  final Alignment begin;
  final Alignment end;

  // heroGradient.phone in tokens.json.
  static const double _middleStop = 0.62;
  static const double _endLightness = 0.29;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.typeColorsOf(pokemon.types.first).background;
    final hsl = HSLColor.fromColor(color);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: begin,
          end: end,
          stops: const [0, _middleStop, 1],
          colors: [
            color,
            hsl.withLightness(hsl.lightness * _middleStop).toColor(),
            hsl.withLightness(hsl.lightness * _endLightness).toColor(),
          ],
        ),
      ),
    );
  }
}

class _HeroNumber extends StatelessWidget {
  const new({required this.pokemon});
  final PokemonDetail pokemon;

  // heroGradient.giantNumber in tokens.json.
  static const double _alpha = 0.16;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Text(
      DisplayFormat.paddedNumber(pokemon.id),
      textScaler: TextScaler.noScaling,
      style: AppTextStyle.heroNumber.copyWith(
        color: context.palette.bg.withValues(alpha: _alpha),
      ),
    ),
  );
}

/// The artwork square of the detail, in the loading skeleton and in the
/// loaded hero (spec, F7, A1; D32).
///
/// The Pokéball waits in it while the detail and then the artwork load; the
/// Pokémon comes out of it as soon as the artwork image is ready, or the
/// "Artwork unavailable" placeholder if there is none or it fails. The
/// views give it one global key per page, so it is the same element in
/// loading and loaded, stacked or side by side, and the Pokéball does not
/// start over when the data arrives.
class PokemonDetailArtwork extends StatefulWidget {
  const new({required this.loaded, this.artworkUrl, super.key});

  /// Whether the detail has arrived: until then there is no URL to load.
  final bool loaded;
  final String? artworkUrl;

  /// The image for an artwork URL, decoded at the given size in pixels where
  /// that saves memory. Tests replace it to load without a network.
  @visibleForTesting
  static ImageProvider Function(String url, int decodeSize) imageFor =
      _cachedImage;

  static ImageProvider _cachedImage(String url, int decodeSize) {
    final image = CachedNetworkImageProvider(
      url,
      cacheManager: pokemonImageCacheManager,
    );
    // On Web the browser decodes the image; resizing does not apply there.
    return kIsWeb
        ? image
        : ResizeImage(image, width: decodeSize, height: decodeSize);
  }

  @override
  State<PokemonDetailArtwork> createState() => _PokemonDetailArtworkState();
}

class _PokemonDetailArtworkState extends State<PokemonDetailArtwork> {
  ImageStream? _stream;
  late final _listener = ImageStreamListener(
    // The stream hands each listener its own copy of the image, which the
    // listener must release; [Image] decodes and holds its own.
    (info, _) {
      info.dispose();
      _settle(ready: true);
    },
    onError: (_, _) => _settle(failed: true),
  );
  bool _ready = false;
  bool _failed = false;

  /// The image being loaded or shown, if any.
  ImageProvider? image;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(PokemonDetailArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artworkUrl != widget.artworkUrl ||
        oldWidget.loaded != widget.loaded) {
      _load();
    }
  }

  void _load() {
    final url = widget.loaded ? widget.artworkUrl : null;
    final decodeSize =
        (PokemonDetailHeroFrame.artworkSize *
                MediaQuery.devicePixelRatioOf(context))
            .round();
    final next = url == null
        ? null
        : PokemonDetailArtwork.imageFor(url, decodeSize);
    if (next == image) return;
    _stream?.removeListener(_listener);
    image = next;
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
  Widget build(BuildContext context) {
    final unavailable = ImageUnavailable(
      label: context.l10n.artworkUnavailable,
    );
    final child = switch ((widget.loaded, image)) {
      (false, _) => null,
      (true, null) => unavailable,
      (true, _) when _failed => unavailable,
      (true, final image?) when _ready => ExcludeSemantics(
        child: Image(image: image),
      ),
      _ => null,
    };
    return PokeballReveal(
      size: PokemonDetailHeroFrame.artworkSize,
      silhouette: _ready,
      child: child,
    );
  }
}
