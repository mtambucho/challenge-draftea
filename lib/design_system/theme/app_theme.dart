import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/theme/reduced_motion_page_transitions_builder.dart';
import 'package:pokedex/design_system/tokens/app_sizes.dart';
import 'package:pokedex/design_system/tokens/app_text_style.dart';

/// The app theme, assembled from the design tokens.
abstract final class AppTheme {
  static ThemeData get dark {
    final palette = AppPalette.dark;
    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      secondary: palette.info,
      onSecondary: palette.onAccent,
      tertiary: palette.warning,
      onTertiary: palette.onAccent,
      error: palette.error,
      onError: palette.onAccent,
      surface: palette.bg,
      onSurface: palette.text,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerLow: palette.surface1,
      surfaceContainer: palette.surface1,
      surfaceContainerHigh: palette.surface2,
      surfaceContainerHighest: palette.surface3,
      outline: palette.textTertiary,
      outlineVariant: palette.surface3,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bg,
      fontFamily: AppTextStyle.bodyFamily,
      textTheme: _textTheme.apply(
        bodyColor: palette.text,
        displayColor: palette.text,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surface3,
        contentTextStyle: AppTextStyle.body.copyWith(color: palette.text),
        behavior: SnackBarBehavior.floating,
      ),
      // Icon-only buttons (back, refresh) show the lime ring with keyboard
      // focus, like the cards; Material only tints them slightly.
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(
                    color: palette.focusRing,
                    width: AppSizes.focusRingWidth,
                  )
                : null,
          ),
        ),
      ),
      // Scrollbars stay visible on web (`V2_WebStates`). Flutter builds them
      // only where the platform expects one (desktop browsers), not on
      // touch devices.
      scrollbarTheme: ScrollbarThemeData(
        thumbVisibility: const WidgetStatePropertyAll(true),
        thickness: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.hovered)
              ? _scrollbarHoverThickness
              : _scrollbarThickness,
        ),
        thumbColor: WidgetStatePropertyAll(palette.textTertiary),
        radius: const Radius.circular(_scrollbarHoverThickness / 2),
      ),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final entry in const PageTransitionsTheme().builders.entries)
            entry.key: ReducedMotionPageTransitionsBuilder(entry.value),
        },
      ),
      extensions: [palette],
    );
  }

  // Scrollbar thumb thickness from `V2_WebStates`.
  static const double _scrollbarThickness = 6;
  static const double _scrollbarHoverThickness = 10;

  /// Maps the design type scale onto the Material slots widgets read from.
  static final TextTheme _textTheme = TextTheme(
    displayLarge: AppTextStyle.displayXl,
    displayMedium: AppTextStyle.displayLg,
    displaySmall: AppTextStyle.displayMd,
    headlineLarge: AppTextStyle.statValue,
    headlineMedium: AppTextStyle.titleLg,
    titleLarge: AppTextStyle.titleMd,
    titleMedium: AppTextStyle.barValue,
    titleSmall: AppTextStyle.cardName,
    labelLarge: AppTextStyle.button,
    bodyLarge: AppTextStyle.body,
    bodyMedium: AppTextStyle.body,
    bodySmall: AppTextStyle.caption,
    labelMedium: AppTextStyle.label,
    labelSmall: AppTextStyle.cardNumber,
  );
}
