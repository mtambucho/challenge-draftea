import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';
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
/// - It shrinks while pressed and rises while hovered (spec, F7 A3), with
///   the ring. Only its paint moves: the area that takes the pointer stays
///   put, so a hovered card never slides out from under the mouse. With
///   "reduce motion" on, both changes are instant.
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

class _PressableCardState extends State<PressableCard>
    with TickerProviderStateMixin {
  final _states = WidgetStatesController();

  /// How pressed and how hovered the card looks, from 0 to 1.
  late final _press = AnimationController(vsync: this);
  late final _hover = AnimationController(vsync: this);
  late final Animation<double> _scale = _press.drive(
    Tween<double>(begin: 1, end: AppMotion.pressScale),
  );
  late final Animation<double> _lift = _hover.drive(
    Tween<double>(begin: 0, end: -AppMotion.hoverLift),
  );

  /// Read here and not when the states change: the ink well also reports
  /// states while the card is being removed, when the context is unusable.
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = AppMotion.reduced(context);
    // Turning "reduce motion" on mid-animation jumps to the end at once.
    if (_reduceMotion) _onStates();
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    _states.dispose();
    _press.dispose();
    _hover.dispose();
    super.dispose();
  }

  void _rebuild() => setState(() {});

  void _onStates() {
    if (!mounted) return;
    final states = _states.value;
    _animate(
      _press,
      active: states.contains(WidgetState.pressed),
      duration: AppMotion.press,
    );
    _animate(
      _hover,
      active: states.contains(WidgetState.hovered),
      duration: AppMotion.hover,
    );
    _rebuild();
  }

  void _animate(
    AnimationController controller, {
    required bool active,
    required Duration duration,
  }) {
    final target = active ? 1.0 : 0.0;
    if (controller.value == target && !controller.isAnimating) return;
    controller.animateTo(
      target,
      duration: _reduceMotion ? Duration.zero : duration,
      curve: AppMotion.standard,
    );
  }

  void _onHighlightMode(FocusHighlightMode mode) => _rebuild();

  @override
  Widget build(BuildContext context) {
    final states = _states.value;
    final showFocusRing =
        states.contains(WidgetState.focused) &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    const ringInset = -(AppSizes.focusRingOffset + AppSizes.focusRingWidth);
    final borderRadius = BorderRadius.circular(widget.radius);

    final card = Stack(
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
    );

    return Semantics(
      container: true,
      button: true,
      label: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: Listenable.merge([_press, _hover]),
        child: card,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, _lift.value),
          transformHitTests: false,
          child: Transform.scale(
            scale: _scale.value,
            transformHitTests: false,
            child: child,
          ),
        ),
      ),
    );
  }
}
