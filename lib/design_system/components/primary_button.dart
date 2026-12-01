import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_sizes.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';

/// The lime pill button used for the main action of a screen or a notice,
/// such as "Retry".
class PrimaryButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.icon,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// The smaller pill of inline notices, such as the load-more error: 48 dp
  /// tall instead of 52, with less horizontal padding (`V2_List`).
  final bool compact;

  static const double _compactPadding = 18;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style =
        FilledButton.styleFrom(
          backgroundColor: palette.accent,
          foregroundColor: palette.onAccent,
          minimumSize: Size(
            AppSizes.minTouchTarget,
            compact ? AppSizes.minTouchTarget : AppSizes.button,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? _compactPadding : AppSpacing.xxl,
          ),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelLarge,
        ).copyWith(
          // The focus ring must be visible on the lime fill: it uses the text
          // colour instead of the accent.
          side: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? BorderSide(
                    color: palette.text,
                    width: AppSizes.focusRingWidth,
                  )
                : null,
          ),
        );

    final icon = this.icon;
    if (icon == null) {
      return FilledButton(
        onPressed: onPressed,
        style: style,
        child: Text(label),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: AppSpacing.xl),
      label: Text(label),
    );
  }
}
