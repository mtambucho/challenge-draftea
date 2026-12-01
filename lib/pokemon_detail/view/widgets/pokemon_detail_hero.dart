import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

class PokemonDetailHero extends StatelessWidget {
  const new({required this.pokemon, super.key});
  final PokemonDetail pokemon;
  static const double height = 392;
  static const double _gradientHeight = 360;
  static const double _artworkSize = 276;
  static const double _artworkTop = 116;
  static const double _numberTop = 52;
  static const double _numberRight = -18;
  // heroGradient.phone, heroGradient.giantNumber from tokens.json.
  static const double _middleStop = 0.62;
  static const double _endLightness = 0.29;
  static const double _numberAlpha = 0.16;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = palette.typeColorsOf(pokemon.types.first).background;
    final hsl = HSLColor.fromColor(color);
    final artworkUrl = pokemon.artworkUrl;
    final decodeSize = (_artworkSize * MediaQuery.devicePixelRatioOf(context))
        .round();
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _gradientHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, _middleStop, 1],
                  colors: [
                    color,
                    hsl.withLightness(hsl.lightness * _middleStop).toColor(),
                    hsl.withLightness(hsl.lightness * _endLightness).toColor(),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: _numberTop,
            right: _numberRight,
            child: ExcludeSemantics(
              child: Text(
                DisplayFormat.paddedNumber(pokemon.id),
                textScaler: TextScaler.noScaling,
                style: AppTextStyle.heroNumber.copyWith(
                  color: palette.bg.withValues(alpha: _numberAlpha),
                ),
              ),
            ),
          ),
          // The sheet rises 32 dp into the hero; artwork paints above its edge.
          Positioned(
            top: _gradientHeight - AppSpacing.xxxl,
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surface1,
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
            height: _artworkSize,
            child: Center(
              child: SizedBox.square(
                dimension: _artworkSize,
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
                        errorWidget: (context, url, error) => ImageUnavailable(
                          label: context.l10n.artworkUnavailable,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
