import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/tokens/app_colors.dart';

/// Background and foreground colours of a Pokémon type.
typedef TypeColors = ({Color background, Color foreground});

/// Semantic colours of the app as a theme extension.
///
/// Widgets read colours from here (`context.palette`) or from the
/// `ColorScheme`, never from [AppColors]. Adding a light theme later means
/// adding another palette, without touching widgets.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const new({
    required this.bg,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.onAccent,
    required this.warning,
    required this.warningBg,
    required this.error,
    required this.info,
    required this.focusRing,
    required this.cardStroke,
    required this.listTints,
    required this.typeColors,
    required this.typeFallback,
  });

  static final AppPalette dark = AppPalette(
    bg: AppColors.bg,
    surface1: AppColors.surface1,
    surface2: AppColors.surface2,
    surface3: AppColors.surface3,
    text: AppColors.text,
    textSecondary: AppColors.text2,
    textTertiary: AppColors.text3,
    accent: AppColors.accent,
    onAccent: AppColors.onAccent,
    warning: AppColors.warning,
    warningBg: AppColors.warningBg,
    error: AppColors.error,
    info: AppColors.info,
    focusRing: AppColors.focusRing,
    cardStroke: AppColors.cardStroke,
    listTints: AppColors.listTints,
    typeColors: {
      for (final entry in AppColors.types.entries)
        entry.key: (
          background: entry.value,
          foreground: AppColors.typesWithLightText.contains(entry.key)
              ? AppColors.white
              : AppColors.onAccent,
        ),
    },
    typeFallback: (background: AppColors.surface3, foreground: AppColors.text),
  );

  final Color bg;
  final Color surface1;
  final Color surface2;
  final Color surface3;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color onAccent;
  final Color warning;
  final Color warningBg;
  final Color error;
  final Color info;

  /// Ring drawn around the element with keyboard focus.
  final Color focusRing;

  /// Thin stroke around cards at rest.
  final Color cardStroke;

  final List<Color> listTints;
  final Map<String, TypeColors> typeColors;
  final TypeColors typeFallback;

  /// Tint of a list card. The list endpoint carries no type, so the tint
  /// cycles through a fixed palette by Pokédex [number].
  Color listTint(int number) => listTints[(number - 1) % listTints.length];

  /// Colours for a type name as returned by the API (for example `fire`).
  /// Unknown names fall back to a neutral pair instead of failing.
  TypeColors typeColorsOf(String name) => typeColors[name] ?? typeFallback;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    // There is a single theme, so there is nothing to interpolate between.
    if (other is! AppPalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension AppPaletteX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
}
