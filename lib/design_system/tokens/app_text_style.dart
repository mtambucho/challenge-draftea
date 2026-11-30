import 'package:material_ui/material_ui.dart';

/// Type scale from `design/tokens.json`.
///
/// Sizes and line heights are in logical pixels; tracking is given in em in
/// the tokens and converted to pixels here. Colour is applied by the theme.
abstract final class AppTextStyle {
  static const displayFamily = 'Space Grotesk';
  static const bodyFamily = 'Inter';

  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _display(double size, double line, {double trackingEm = 0}) {
    return TextStyle(
      fontFamily: displayFamily,
      fontWeight: FontWeight.w700,
      fontSize: size,
      height: line / size,
      letterSpacing: size * trackingEm,
      fontFeatures: _tabular,
    );
  }

  /// Desktop header and detail name on wide screens.
  static final TextStyle displayXl = _display(64, 64, trackingEm: -0.04);

  /// List header on phones.
  static final TextStyle displayLg = _display(48, 52, trackingEm: -0.03);

  /// Detail name on phones.
  static final TextStyle displayMd = _display(40, 44, trackingEm: -0.03);

  /// Height and weight values.
  static final TextStyle statValue = _display(34, 40);

  /// Titles of empty and error states.
  static final TextStyle titleLg = _display(28, 34);

  /// Section headers and the collapsed app bar.
  static final TextStyle titleMd = _display(22, 28);

  /// Value next to a stat bar.
  static final TextStyle barValue = _display(20, 24);

  /// Pokémon name on a list card.
  static final TextStyle cardName = _display(19, 24);

  /// Buttons.
  static final TextStyle button = _display(16, 20);

  /// Body copy.
  static const body = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w400,
    fontSize: 15,
    height: 22 / 15,
    // Explicit zero: otherwise the theme fills in Material's default tracking.
    letterSpacing: 0,
  );

  /// Uppercase labels and badges. The widget applies the uppercase.
  static const label = TextStyle(
    fontFamily: bodyFamily,
    fontWeight: FontWeight.w600,
    fontSize: 12,
    height: 16 / 12,
    letterSpacing: 12 * 0.08,
  );
}
