import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

/// A static base-stat meter. Pokémon base stats have a maximum of 255.
class StatBar extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.color,
    super.key,
  });
  final String label;
  final int value;
  final Color color;
  static const maximum = 255;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final largeText =
        MediaQuery.textScalerOf(context).scale(1) >
        AppBreakpoints.largeTextScale;
    final labels = Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: theme.labelMedium?.copyWith(
              color: context.palette.textSecondary,
            ),
          ),
        ),
        Text('$value', style: theme.titleMedium),
      ],
    );
    final bar = ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.statBar / 2),
        child: SizedBox(
          height: AppSizes.statBar,
          child: ColoredBox(
            color: context.palette.surface3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (value / maximum).clamp(0, 1),
                child: ColoredBox(color: color, child: const SizedBox.expand()),
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: label,
      value: '$value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: largeText
            ? Column(
                children: [
                  labels,
                  const SizedBox(height: AppSpacing.sm),
                  bar,
                ],
              )
            : Row(
                children: [
                  SizedBox(width: _labelWidth, child: labels),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: bar),
                ],
              ),
      ),
    );
  }

  static const double _labelWidth = 108;
}
