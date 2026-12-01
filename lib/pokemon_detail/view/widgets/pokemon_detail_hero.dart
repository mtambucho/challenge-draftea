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

  /// Keeps the artwork slot, where the sprite's flight lands, the same
  /// element from loading to loaded (see [PokemonHero]).
  final Key? artworkKey;

  @override
  Widget build(BuildContext context) => PokemonDetailHeroFrame(
    id: pokemon.id,
    artworkKey: artworkKey,
    background: _HeroGradient(
      pokemon: pokemon,
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ),
    number: _HeroNumber(pokemon: pokemon),
    artwork: _HeroArtwork(pokemon: pokemon),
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
    id: pokemon.id,
    artworkKey: artworkKey,
    background: _HeroGradient(pokemon: pokemon, begin: _begin, end: _end),
    number: _HeroNumber(pokemon: pokemon),
    artwork: _HeroArtwork(pokemon: pokemon),
  );
}

/// Geometry of the stacked hero, shared by the loaded detail and its
/// skeleton, so the sprite's flight lands on the same rectangle whether the
/// data has arrived or not, and the content does not move when it does.
class PokemonDetailHeroFrame extends StatelessWidget {
  const new({
    required this.id,
    required this.background,
    required this.artwork,
    this.number,
    this.artworkKey,
    super.key,
  });

  final int id;
  final Widget background;
  final Widget? number;

  /// Drawn at [artworkSize] in the slot where the sprite's flight lands.
  final Widget artwork;
  final Key? artworkKey;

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
          child: Center(
            child: _ArtworkSlot(id: id, slotKey: artworkKey, child: artwork),
          ),
        ),
      ],
    ),
  );
}

/// Geometry of the side-by-side hero pane, shared by the loaded detail and
/// its skeleton (see [PokemonDetailHeroFrame]).
class PokemonDetailSideHeroFrame extends StatelessWidget {
  const new({
    required this.id,
    required this.background,
    required this.artwork,
    this.number,
    this.artworkKey,
    super.key,
  });

  final int id;
  final Widget background;
  final Widget? number;

  /// Drawn at [PokemonDetailHeroFrame.artworkSize], scaled down to fit.
  final Widget artwork;
  final Key? artworkKey;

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
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: _ArtworkSlot(id: id, slotKey: artworkKey, child: artwork),
          ),
        ),
      ),
    ],
  );
}

/// Where the sprite's flight from the list card lands.
class _ArtworkSlot extends StatelessWidget {
  const new({required this.id, required this.child, this.slotKey});
  final int id;
  final Key? slotKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => PokemonHero(
    key: slotKey,
    id: id,
    landing: true,
    child: SizedBox.square(
      dimension: PokemonDetailHeroFrame.artworkSize,
      child: child,
    ),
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

class _HeroArtwork extends StatelessWidget {
  const new({required this.pokemon});
  final PokemonDetail pokemon;

  @override
  Widget build(BuildContext context) {
    final artworkUrl = pokemon.artworkUrl;
    final decodeSize =
        (PokemonDetailHeroFrame.artworkSize *
                MediaQuery.devicePixelRatioOf(context))
            .round();
    return artworkUrl == null
        ? ImageUnavailable(label: context.l10n.artworkUnavailable)
        : CachedNetworkImage(
            imageUrl: artworkUrl,
            cacheManager: pokemonImageCacheManager,
            imageBuilder: (context, provider) =>
                ExcludeSemantics(child: Image(image: provider)),
            fadeInDuration: Duration.zero,
            fadeOutDuration: Duration.zero,
            placeholderFadeInDuration: Duration.zero,
            memCacheWidth: kIsWeb ? null : decodeSize,
            memCacheHeight: kIsWeb ? null : decodeSize,
            placeholder: (context, url) =>
                const SkeletonBox(radius: AppRadius.spriteSkeleton),
            errorWidget: (context, url, error) =>
                ImageUnavailable(label: context.l10n.artworkUnavailable),
          );
  }
}
