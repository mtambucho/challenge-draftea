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

  /// Scale of a card while pressed (`motion.press.scale`).
  static const double pressScale = 0.97;

  /// How far a hovered card rises, in logical pixels (`motion.hover`).
  static const double hoverLift = 4;

  /// The shimmer band: white at this opacity (`motion.shimmer.band`).
  static const double shimmerBandAlpha = 0.07;

  /// Angle of the shimmer band, in CSS degrees (`motion.shimmer.band`).
  static const double shimmerBandAngle = 105;

  /// Scroll distance over which the list header badge fades out, in logical
  /// pixels (`V2_Motion`, header collapse).
  static const double headerBadgeFade = 40;

  /// The Pokéball opening and the Pokémon coming out of it (spec, F7, A1;
  /// D32; not in tokens.json).
  static const pokeballOpen = Duration(milliseconds: 1000);

  /// The least the Pokéball waits, after the page transition, before it
  /// opens: a first swing to each side, so the opening is always seen (D32;
  /// not in tokens.json).
  static const pokeballMinWait = Duration(milliseconds: 700);

  /// One back-and-forth of the waiting Pokéball, pause included (D32; not
  /// in tokens.json).
  static const pokeballWobble = Duration(milliseconds: 1400);

  /// How far the waiting Pokéball shifts to each side, as a fraction of its
  /// width (D32; not in tokens.json).
  static const double pokeballWobbleShift = 0.06;

  /// Each swing of the waiting Pokéball eases in and out (D32; not in
  /// tokens.json).
  static const Curve pokeballWobbleCurve = Curves.easeInOut;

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
