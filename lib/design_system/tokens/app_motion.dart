import 'package:flutter/widgets.dart';

/// Durations and curves from `design/tokens.json`.
abstract final class AppMotion {
  static const heroTransition = Duration(milliseconds: 420);
  static const sheetRise = Duration(milliseconds: 320);
  static const sheetRiseDelay = Duration(milliseconds: 80);
  static const statFill = Duration(milliseconds: 600);
  static const statFillStagger = Duration(milliseconds: 40);
  static const shimmer = Duration(milliseconds: 1400);
  static const press = Duration(milliseconds: 90);
  static const hover = Duration(milliseconds: 160);

  static const Curve standard = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutQuart;

  /// Whether the platform asks to reduce motion. When it does, every
  /// animation of the app is an instant change: no tweens, no fades, no
  /// shimmer sweep, and bars and counters drawn at their final value
  /// (`design/README.md`, Motion).
  static bool reduced(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  /// The single place where "reduce motion" is honoured for durations:
  /// [duration], or [Duration.zero] when the platform asks to disable
  /// animations. Every animated widget of the app takes its duration from
  /// here.
  static Duration resolve(BuildContext context, Duration duration) {
    return reduced(context) ? Duration.zero : duration;
  }

  /// The animation style for Material widgets that take one, such as a
  /// snack bar: no animation when the platform asks to reduce motion, the
  /// widget default otherwise.
  static AnimationStyle? animationStyle(BuildContext context) {
    return reduced(context) ? AnimationStyle.noAnimation : null;
  }
}
