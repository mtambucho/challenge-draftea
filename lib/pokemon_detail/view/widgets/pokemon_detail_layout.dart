import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

/// Lays out the detail by the available width (spec, F4):
///
/// - under 600 dp, stacked: hero above the content, one scroll;
/// - from 600 dp, side by side: hero on the left, content scrolling on the
///   right;
/// - from 840 dp, side by side, centred and at most 1120 dp wide.
///
/// The orientation is never read. Both layouts share a [PageStorageKey], so
/// crossing a breakpoint while resizing or rotating keeps the scroll offset.
class PokemonDetailLayout extends StatelessWidget {
  const new({
    required this.hero,
    required this.content,
    this.banner,
    super.key,
  });

  /// Builds the hero for the stacked (`false`) or side-by-side (`true`)
  /// layout.
  final Widget Function({required bool sideBySide}) hero;

  final Widget content;

  /// The saved-data pill: right of the back button when stacked, at the top
  /// of the content pane when side by side.
  final Widget? banner;

  static const scrollKey = PageStorageKey<String>('pokemon-detail-scroll');

  /// Share of the width given to the hero pane (`V2_DetailLandscape`:
  /// 372 of 844).
  static const double heroFraction = 0.44;

  /// The hero pane stops growing here, so wide windows give the room to the
  /// content.
  static const double maxHeroWidth = 460;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        AppBreakpoints.detailIsSideBySide(constraints.maxWidth)
        ? _sideBySide(context, constraints.maxWidth)
        : _stacked(),
  );

  Widget _stacked() => Stack(
    children: [
      SingleChildScrollView(
        key: scrollKey,
        child: Column(children: [hero(sideBySide: false), content]),
      ),
      Positioned(
        top: AppSpacing.md,
        left: AppSpacing.md,
        right: AppSpacing.lg,
        child: Row(
          children: [
            const DetailBackButton(),
            if (banner case final banner?) ...[
              const SizedBox(width: AppSpacing.md),
              Expanded(child: banner),
            ],
          ],
        ),
      ),
    ],
  );

  Widget _sideBySide(BuildContext context, double width) {
    // The same widget tree at every side-by-side width, so resizing between
    // 600 and 840 dp keeps the scroll position without a storage round trip.
    final frameWidth = width < AppBreakpoints.expanded
        ? width
        : width.clamp(0, AppBreakpoints.maxDetailWidth).toDouble();
    final heroWidth = (frameWidth * heroFraction).clamp(0, maxHeroWidth);
    return Center(
      child: SizedBox(
        width: frameWidth,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: heroWidth.toDouble(),
              child: hero(sideBySide: true),
            ),
            // The sheet overlaps the hero by its radius, as in the stacked
            // layout, but from the side.
            Positioned(
              left: heroWidth - AppRadius.sheet,
              top: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.surface1,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(AppRadius.sheet),
                  ),
                ),
                // Clears the rounded edge, so the content starts past the
                // hero instead of flush with it.
                child: Padding(
                  padding: const EdgeInsets.only(left: AppRadius.sheet),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (banner case final banner?)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.xxl,
                            AppSpacing.xl,
                            0,
                          ),
                          child: banner,
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          key: scrollKey,
                          padding: const EdgeInsets.only(top: AppSpacing.xxl),
                          child: content,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              child: DetailBackButton(),
            ),
          ],
        ),
      ),
    );
  }
}

/// The round back button over the hero. It always goes to the list, also
/// when the detail was opened from a pasted URL (spec, F2).
class DetailBackButton extends StatelessWidget {
  const new({super.key});

  // `color.heroScrim` in design/tokens.json.
  static const _scrimAlpha = 0.32;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: context.l10n.backToPokedex,
    style: IconButton.styleFrom(
      minimumSize: const Size.square(AppSizes.minTouchTarget),
      backgroundColor: context.palette.bg.withValues(alpha: _scrimAlpha),
      foregroundColor: context.palette.text,
    ),
    onPressed: () => context.goNamed(AppRoutes.pokedex),
    icon: const Icon(Icons.arrow_back_rounded),
  );
}
