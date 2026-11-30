import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/theme/app_palette.dart';
import 'package:pokedex/design_system/tokens/app_radius.dart';
import 'package:pokedex/design_system/tokens/app_spacing.dart';
import 'package:pokedex/design_system/tokens/app_text_style.dart';

/// A thin amber banner for a non-blocking notice, such as saved data that
/// could not be updated (design: offline banner of
/// `design/source/V2_List.dc.html`).
class NoticeBanner extends StatelessWidget {
  const new({required this.message, required this.icon, super.key});

  final String message;
  final IconData icon;

  static const double _minHeight = 36;
  static const double _iconSize = 16;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 6,
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _minHeight),
        padding: _padding,
        decoration: BoxDecoration(
          color: palette.warningBg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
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
                style: AppTextStyle.notice.copyWith(color: palette.warning),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
