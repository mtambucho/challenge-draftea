import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';

/// Wraps a platform page transition so that, with "reduce motion" on, the
/// new page appears at once (`design/README.md`, Motion).
///
/// It still delegates to [fallback] with the animations frozen at their end
/// values, instead of returning the page alone: on iOS that keeps the back
/// swipe gesture, which the Cupertino transition adds. With reduce motion
/// the page does not follow the finger during the swipe; it leaves when the
/// finger lifts.
class ReducedMotionPageTransitionsBuilder extends PageTransitionsBuilder {
  const new(this.fallback);

  final PageTransitionsBuilder fallback;

  // Timing comes from [fallback], so normal motion keeps each platform's
  // own durations.
  @override
  Duration get transitionDuration => fallback.transitionDuration;

  @override
  Duration get reverseTransitionDuration => fallback.reverseTransitionDuration;

  /// The transition [fallback] applies to the page underneath, frozen the
  /// same way.
  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    final delegated = fallback.delegatedTransition;
    if (delegated == null) return null;
    return (context, animation, secondaryAnimation, allowSnapshotting, child) {
      final reduced = AppMotion.reduced(context);
      return delegated(
        context,
        reduced ? kAlwaysCompleteAnimation : animation,
        reduced ? kAlwaysDismissedAnimation : secondaryAnimation,
        allowSnapshotting,
        child,
      );
    };
  }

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
