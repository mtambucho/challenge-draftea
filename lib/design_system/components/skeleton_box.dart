import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/components/skeleton_shimmer.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// A placeholder block shown while content loads.
///
/// Under a [SkeletonShimmer] it carries the shared shimmer band (spec, F7
/// A2); with "reduce motion" on, or without a shimmer above, it is static.
/// It is decorative: screen readers skip it.
class SkeletonBox extends StatelessWidget {
  const new({required this.radius, this.width, this.height, super.key});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: SkeletonShimmerPaint(
          color: context.palette.surface2,
          radius: radius,
          shimmer: AppMotion.reduced(context)
              ? null
              : SkeletonShimmer.maybeOf(context),
        ),
      ),
    );
  }
}
