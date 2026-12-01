import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_motion.dart';
import 'package:pokedex/design_system/tokens/app_radius.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';

/// A floating, non-blocking notice: the icon of a case in a coloured disc
/// and a line of body text, 24 dp above the bottom
/// (`V2_S_List_RefreshFailed_*`). What is behind it stays usable.
abstract final class NoticeSnackBar {
  static const double _disc = 32;
  static const double _iconSize = 18;
  static const double _minHeight = 56;

  /// Replaces the current notice, if any, with this one. With "reduce
  /// motion" on it appears and leaves without animation.
  static void show(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String message,
  }) {
    final palette = context.palette;
    final snackBar = SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: palette.surface3,
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.row),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: _minHeight - 2 * AppSpacing.md,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: _disc,
                height: _disc,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, size: _iconSize, color: palette.onAccent),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        snackBar,
        snackBarAnimationStyle: AppMotion.animationStyle(context),
      );
  }
}
