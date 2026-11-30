import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_radius.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';
import 'package:pokedex/design_system/tokens/app_text_style.dart';

/// Which saved-data banner to show.
enum SavedDataBannerVariant {
  /// The system reports no network: amber text on the warning background.
  offline,

  /// Any other failure: light text on surface 3 with an amber icon.
  stale,
}

/// A thin, persistent and non-blocking banner shown over saved data after
/// updating it failed (`V2_S_List_OfflineBanner`, `V2_S_List_StaleBanner`).
class SavedDataBanner extends StatelessWidget {
  const new({required this.variant, required this.label, super.key});

  final SavedDataBannerVariant variant;
  final String label;

  static const double _minHeight = 36;
  static const double _iconSize = 16;
  static const _padding = EdgeInsets.symmetric(horizontal: 14, vertical: 6);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, foreground, icon) = switch (variant) {
      SavedDataBannerVariant.offline => (
        palette.warningBg,
        palette.warning,
        Icons.cloud_off,
      ),
      SavedDataBannerVariant.stale => (
        palette.surface3,
        palette.text,
        Icons.sync_problem,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: _padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          children: [
            Icon(icon, size: _iconSize, color: palette.warning),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                label,
                style: AppTextStyle.caption.copyWith(
                  fontWeight: FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
