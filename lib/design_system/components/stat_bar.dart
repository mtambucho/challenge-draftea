import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

/// A base-stat meter. Pokémon base stats have a maximum of 255.
///
/// When it appears, its bar fills from empty to [value] (spec, F7 A5),
/// [order] steps of `AppMotion.statFillStagger` after the first bar. Only
/// the bar moves: the number and what screen readers announce are the final
/// value from the start. With "reduce motion" on, the bar is drawn full.
class StatBar extends StatefulWidget {
  const new({
    required this.label,
    required this.value,
    required this.color,
    this.order = 0,
    super.key,
  });
  final String label;
  final int value;
  final Color color;

  /// Position among the bars that fill together, from the top.
  final int order;

  static const maximum = 255;

  @override
  State<StatBar> createState() => _StatBarState();
}

class _StatBarState extends State<StatBar> with SingleTickerProviderStateMixin {
  late final AnimationController _fill;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final delay = AppMotion.statFillStagger * widget.order;
    final total = delay + AppMotion.statFill;
    _fill = AnimationController(vsync: this, duration: total);
    _progress = CurvedAnimation(
      parent: _fill,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppMotion.standard,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Checked first: turning "reduce motion" on mid-fill draws the bar full
    // at once.
    if (AppMotion.reduced(context)) {
      _fill.value = 1;
    } else if (!_fill.isCompleted && !_fill.isAnimating) {
      _fill.forward();
    }
  }

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final value = widget.value;
    final color = widget.color;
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
                widthFactor: (value / StatBar.maximum).clamp(0, 1),
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (context, child) => Transform.scale(
                    scaleX: _progress.value,
                    alignment: Alignment.centerLeft,
                    child: child,
                  ),
                  child: ColoredBox(
                    key: const Key('statBar_fill'),
                    color: color,
                    child: const SizedBox.expand(),
                  ),
                ),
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
