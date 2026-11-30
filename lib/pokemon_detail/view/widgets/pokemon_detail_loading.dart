import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

class PokemonDetailLoadingView extends StatelessWidget {
  const new({super.key});
  static const double _heroHeight = 328;
  static const double _artworkSize = 200;
  static const double _nameWidth = 220;
  static const double _measurementHeight = 88;

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.pokedexLoadingLabel,
    child: SingleChildScrollView(
      child: ExcludeSemantics(
        child: Column(
          children: [
            Container(
              height: _heroHeight,
              alignment: Alignment.center,
              color: context.palette.surface3,
              child: const SkeletonBox(
                radius: AppRadius.line,
                width: _artworkSize,
                height: _artworkSize,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: context.palette.surface1,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.huge),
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
          ],
        ),
      ),
    ),
  );
}
