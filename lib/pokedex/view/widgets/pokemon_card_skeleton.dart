import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

/// Placeholder of a `PokemonCard`-sized cell while the first page loads.
class PokemonCardSkeleton extends StatelessWidget {
  const new({required this.index, super.key});

  /// Position in the grid; it varies the width of the name bar.
  final int index;

  static const double _spriteBox = 92;
  static const double _spriteTop = 28;
  static const double _numberWidth = 40;
  static const double _numberHeight = 10;
  static const double _numberBottom = 42;
  static const double _nameHeight = 16;
  static const double _nameBottom = 18;
  static const _nameWidths = <double>[92, 120, 104, 84, 112, 96];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surface1,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: _spriteTop,
              left: 0,
              right: 0,
              child: Center(
                child: SkeletonBox(
                  width: _spriteBox,
                  height: _spriteBox,
                  radius: AppRadius.spriteSkeleton,
                ),
              ),
            ),
            const Positioned(
              left: AppSpacing.lg,
              bottom: _numberBottom,
              child: SkeletonBox(
                width: _numberWidth,
                height: _numberHeight,
                radius: _numberHeight / 2,
              ),
            ),
            Positioned(
              left: AppSpacing.lg,
              bottom: _nameBottom,
              child: SkeletonBox(
                width: _nameWidths[index % _nameWidths.length],
                height: _nameHeight,
                radius: _nameHeight / 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
