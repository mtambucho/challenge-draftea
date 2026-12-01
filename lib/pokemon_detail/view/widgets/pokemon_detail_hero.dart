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
  const new({required this.pokemon, super.key});
  final PokemonDetail pokemon;
  static const double height = 392;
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
          child: _HeroGradient(
            pokemon: pokemon,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        Positioned(
          top: _numberTop,
          right: _numberRight,
          child: _HeroNumber(pokemon: pokemon),
        ),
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
          height: _HeroArtwork.maxSize,
          child: Center(
            child: _HeroArtwork(pokemon: pokemon, size: _HeroArtwork.maxSize),
          ),
        ),
      ],
    ),
  );
}

/// The hero pane beside the content in the side-by-side detail
/// (`V2_DetailLandscape`): full height, with the artwork centred and scaled
/// down to fit the pane.
class PokemonDetailSideHero extends StatelessWidget {
  const new({required this.pokemon, super.key});
  final PokemonDetail pokemon;

  // The giant number sits low on the left and bleeds off the bottom edge.
  static const double _numberBottom = -28;

  // Room kept clear above and below the artwork for the back button.
  static const double _artworkClearance =
      AppSizes.minTouchTarget + AppSpacing.md;

  // `heroGradient.landscape` in design/tokens.json: the phone stops at 160°.
  static const _begin = Alignment(-0.34, -0.94);
  static const _end = Alignment(0.34, 0.94);

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _HeroGradient(pokemon: pokemon, begin: _begin, end: _end),
      Positioned(
        left: AppSpacing.lg,
        bottom: _numberBottom,
        child: _HeroNumber(pokemon: pokemon),
      ),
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
            child: _HeroArtwork(pokemon: pokemon, size: _HeroArtwork.maxSize),
          ),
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

class _HeroArtwork extends StatelessWidget {
  const new({required this.pokemon, required this.size});
  final PokemonDetail pokemon;
  final double size;

  static const double maxSize = 276;

  @override
  Widget build(BuildContext context) {
    final artworkUrl = pokemon.artworkUrl;
    final decodeSize = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return SizedBox.square(
      dimension: size,
      child: artworkUrl == null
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
            ),
    );
  }
}
