import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_radius.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';

/// A thin amber banner for a non-blocking notice, such as saved data that
/// could not be updated (design: `V2_S_List_OfflineBanner`).
class NoticeBanner extends StatelessWidget {
  const new({required this.message, required this.icon, super.key});

  final String message;
  final IconData icon;

  static const double _iconSize = 18;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.warningBg,
          borderRadius: BorderRadius.circular(AppRadius.line),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(icon, size: _iconSize, color: palette.warning),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: palette.warning),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
