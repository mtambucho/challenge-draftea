/// Width thresholds and the layout rules derived from them.
///
/// Layout depends on the available width, never on the orientation
/// (spec, F4).
abstract final class AppBreakpoints {
  /// From this width up: 4-column list and side-by-side detail.
  static const double medium = 600;

  /// From this width up: 5-column list and centred detail.
  static const double expanded = 840;

  /// From this width up: 6-column list.
  static const double wide = 1200;

  /// Maximum width of the list content.
  static const double maxListWidth = 1280;

  /// Maximum width of the detail content.
  static const double maxDetailWidth = 1120;

  /// Above this text scale factor the list uses fewer, wider columns.
  static const double largeTextScale = 1.5;

  /// Number of list columns for the available [width] and [textScale].
  static int listColumns({required double width, double textScale = 1}) {
    final largeText = textScale > largeTextScale;
    if (width < medium) return largeText ? 1 : 2;
    if (width < expanded) return largeText ? 2 : 4;
    if (width < wide) return largeText ? 3 : 5;
    return largeText ? 3 : 6;
  }

  /// Whether the detail shows the hero beside the content instead of above.
  static bool detailIsSideBySide(double width) => width >= medium;
}
