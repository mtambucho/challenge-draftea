import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_artwork.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';

/// The hero while the detail loads, for the stacked or the side-by-side
/// layout.
///
/// It uses the same frame as the loaded hero, not the 328 dp hero with a
/// 200 dp block of `V2_S_Detail_Loading`: the Pokéball waits in the artwork
/// square, in the same place whether the data has arrived or not, and the
/// content does not jump when it does (spec, F7, A1; D32, D33).
class PokemonDetailLoadingHero extends StatelessWidget {
  const new({required this.sideBySide, this.artworkKey, super.key});
  final bool sideBySide;

  /// See [PokemonDetailHero.artworkKey].
  final Key? artworkKey;

  @override
  Widget build(BuildContext context) {
    final background = ColoredBox(color: context.palette.surface3);
    // The Pokéball waits here until the detail and its artwork arrive.
    final artwork = PokemonDetailArtwork(key: artworkKey);
    return ExcludeSemantics(
      child: sideBySide
          ? PokemonDetailSideHeroFrame(background: background, artwork: artwork)
          : PokemonDetailHeroFrame(background: background, artwork: artwork),
    );
  }
}

/// Static skeleton of the sheet (`V2_S_Detail_Loading`), laid out like the
/// loaded content.
///
/// The view lays it out with the same `PokemonDetailLayout` as the loaded
/// detail. The back button lives outside that layout so keyboard focus also
/// survives changes to an error state or across a breakpoint.
class PokemonDetailLoadingContent extends StatelessWidget {
  const new({super.key});
  static const double _nameWidth = 220;
  static const double _measurementHeight = 88;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.pokedexLoadingLabel,
    child: ExcludeSemantics(
      // Starts where the loaded content starts: the top of the sheet is
      // part of the hero frame, in both layouts.
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        color: context.palette.surface1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(
              radius: AppRadius.line,
              width: AppSizes.button,
              height: AppSpacing.lg,
            ),
            const SizedBox(height: AppSpacing.md),
            const SkeletonBox(
              radius: AppRadius.line,
              width: _nameWidth,
              height: AppSpacing.huge,
            ),
            const SizedBox(height: AppSpacing.md),
            const Row(
              children: [
                Expanded(
                  child: SkeletonBox(
                    radius: AppRadius.line,
                    height: AppSizes.typePill,
                  ),
                ),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SkeletonBox(
                    radius: AppRadius.line,
                    height: AppSizes.typePill,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            const Row(
              children: [
                Expanded(
                  child: SkeletonBox(
                    radius: AppRadius.line,
                    height: _measurementHeight,
                  ),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SkeletonBox(
                    radius: AppRadius.line,
                    height: _measurementHeight,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            for (var i = 0; i < 6; i++)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SkeletonBox(
                  radius: AppRadius.line,
                  height: AppSizes.statBar,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
