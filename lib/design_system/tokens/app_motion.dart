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

  /// The single place where "reduce motion" is honoured: returns
  /// [Duration.zero] when the platform asks to disable animations.
  static Duration resolve(BuildContext context, Duration duration) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
  }
}
