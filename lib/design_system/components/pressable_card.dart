import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_radius.dart';
import 'package:pokedex/design_system/tokens/app_sizes.dart';

/// Builds the look of a [PressableCard] for its current interaction states
/// (`hovered`, `focused`, `pressed`).
typedef PressableCardBuilder = Widget Function(
  BuildContext context,
  Set<WidgetState> states,
);

/// A card that can be tapped, hovered and focused.
///
/// - It is an [InkWell], so it takes focus with Tab and activates with Enter
///   or Space.
/// - It draws no ripple: [builder] receives the states and decides the look.
/// - With keyboard focus it draws the lime ring outside its bounds; a click
///   or a tap never shows it.
/// - Screen readers announce it as a single button with [semanticLabel]; the
///   content built by [builder] is excluded.
class PressableCard extends StatefulWidget {
  const new({
    required this.builder,
    required this.onTap,
    required this.semanticLabel,
    this.radius = AppRadius.card,
    super.key,
  });

  final PressableCardBuilder builder;
  final VoidCallback onTap;
  final String semanticLabel;
  final double radius;

  @override
  State<PressableCard> createState() => _PressableCardState();
}

class _PressableCardState extends State<PressableCard> {
  final _states = WidgetStatesController();

  @override
  void initState() {
    super.initState();
    _states.addListener(_rebuild);
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    _states.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onHighlightMode(FocusHighlightMode mode) => _rebuild();

  @override
  Widget build(BuildContext context) {
    final states = _states.value;
    final showFocusRing =
        states.contains(WidgetState.focused) &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    const ringInset = -(AppSizes.focusRingOffset + AppSizes.focusRingWidth);
    final borderRadius = BorderRadius.circular(widget.radius);

    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              statesController: _states,
              onTap: widget.onTap,
              borderRadius: borderRadius,
              splashFactory: NoSplash.splashFactory,
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              child: ExcludeSemantics(child: widget.builder(context, states)),
            ),
          ),
          if (showFocusRing)
            Positioned.fill(
              left: ringInset,
              top: ringInset,
              right: ringInset,
              bottom: ringInset,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const Key('pressableCard_focusRing'),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: context.palette.focusRing,
                      width: AppSizes.focusRingWidth,
                    ),
                    borderRadius: BorderRadius.circular(
                      widget.radius - ringInset,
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
