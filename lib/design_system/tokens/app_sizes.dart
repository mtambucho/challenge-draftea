/// Component sizes from `design/tokens.json` (`components`) and the focus
/// ring from `design/README.md`, in logical pixels.
abstract final class AppSizes {
  /// Type pill minimum height (`components.pill`).
  static const double typePill = 36;

  /// Static stat bar thickness (`components.statBar`).
  static const double statBar = 12;

  /// Minimum size of anything that can be tapped.
  static const double minTouchTarget = 48;

  /// Height of the main button (full pill).
  static const double button = 52;

  /// Width of the keyboard focus ring.
  static const double focusRingWidth = 3;

  /// Gap between an element and its focus ring.
  static const double focusRingOffset = 3;

  /// Size of the list sprite as served by the sprites repository.
  static const double spriteSource = 96;

  /// The list sprite is drawn at an integer scale so its pixels stay sharp.
  static const double spriteScale = 2;
}
