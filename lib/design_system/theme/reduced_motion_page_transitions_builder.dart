import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// Wraps a platform page transition so that, with "reduce motion" on, the
/// new page appears at once (`design/README.md`, Motion).
///
/// It still delegates to [fallback] with the animations frozen at their end
/// values, instead of returning the page alone: on iOS that keeps the back
/// swipe gesture, which the Cupertino transition adds.
class ReducedMotionPageTransitionsBuilder extends PageTransitionsBuilder {
  const new(this.fallback);

  final PageTransitionsBuilder fallback;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final reduced = AppMotion.reduced(context);
    return fallback.buildTransitions(
      route,
      context,
      reduced ? kAlwaysCompleteAnimation : animation,
      reduced ? kAlwaysDismissedAnimation : secondaryAnimation,
      child,
    );
  }
}
