import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';

/// A static placeholder block shown while content loads.
///
/// It is decorative: screen readers skip it. The shimmer of the design is
/// optional polish (spec, P2).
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.surface2,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}
