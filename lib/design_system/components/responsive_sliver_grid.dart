import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_breakpoints.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';

/// A lazily built grid whose column count follows the available width and the
/// text scale (spec, F4), with its content limited to
/// [AppBreakpoints.maxListWidth] and centred.
class ResponsiveSliverGrid extends StatelessWidget {
  const new({
    required this.itemCount,
    required this.itemBuilder,
    required this.childAspectRatio,
    this.minChildHeight = 0,
    super.key,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Width divided by height of each cell.
  final double childAspectRatio;

  /// Cells never get shorter than this, even when narrow columns would make
  /// them so with [childAspectRatio].
  final double minChildHeight;

  static const double spacing = AppSpacing.md;

  /// Horizontal padding that keeps the content of a list at most
  /// [AppBreakpoints.maxListWidth] wide and centred in [width]. Other slivers
  /// of the same screen use it to line up with the grid.
  static double horizontalInset(double width) {
    return math.max(AppSpacing.lg, (width - AppBreakpoints.maxListWidth) / 2);
  }

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final inset = horizontalInset(width);
        final columns = AppBreakpoints.listColumns(
          width: width,
          textScale: textScale,
        );
        final cellWidth =
            (width - 2 * inset - (columns - 1) * spacing) / columns;
        return SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              mainAxisExtent: math.max(
                cellWidth / childAspectRatio,
                minChildHeight,
              ),
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
          ),
        );
      },
    );
  }
}
