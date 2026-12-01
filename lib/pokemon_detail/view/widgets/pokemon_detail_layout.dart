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
/// The orientation is never read. Both layouts reuse the scroll view, so
/// crossing a breakpoint also keeps the offset during an ongoing gesture.
class PokemonDetailLayout extends StatefulWidget {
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

  /// The saved-data pill: right of the back button when stacked (in its
  /// own row with enlarged text), at the top of the content pane when side
  /// by side.
  final Widget? banner;

  static const scrollKey = PageStorageKey<String>('pokemon-detail-scroll');

  /// Share of the width given to the hero pane (`V2_DetailLandscape`:
  /// 372 of 844).
  static const double heroFraction = 0.44;

  /// The hero pane stops growing here, so wide windows give the room to the
  /// content.
  static const double maxHeroWidth = 460;

  @override
  State<PokemonDetailLayout> createState() => _PokemonDetailLayoutState();
}

class _PokemonDetailLayoutState extends State<PokemonDetailLayout> {
  // PageStorage only saves an offset when scrolling ends. Reparent the
  // scroll view so a resize during a drag or fling also keeps its position.
  final GlobalKey _scrollViewKey = GlobalKey();

  Widget Function({required bool sideBySide}) get hero => widget.hero;
  Widget get content => widget.content;
  Widget? get banner => widget.banner;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        AppBreakpoints.detailIsSideBySide(constraints.maxWidth)
        ? _sideBySide(context, constraints.maxWidth)
        : _stacked(context),
  );

  Widget _stacked(BuildContext context) {
    final scroll = KeyedSubtree(
      key: PokemonDetailLayout.scrollKey,
      child: SingleChildScrollView(
        key: _scrollViewKey,
        // Primary, so PageDown and PageUp scroll it on desktop even when
        // the focus is on the back button, outside the scroll view.
        primary: true,
        child: Column(children: [hero(sideBySide: false), content]),
      ),
    );
    // At the default text size the hero is full bleed and the back button
    // floats over it, as designed (`V2_Detail`). Enlarged text makes the
    // content long enough to rest under the button (spec, F6), so the
    // navigation gets its own row outside the scroll viewport instead.
    // The scroll view keeps its global key, so switching keeps the offset.
    if (MediaQuery.textScalerOf(context).scale(1) > 1) {
      return Column(
        children: [
          _navigationRow(),
          Expanded(child: scroll),
        ],
      );
    }
    return Stack(
      children: [
        scroll,
        if (banner case final banner?)
          Positioned(
            top: AppSpacing.md,
            // Leave room for the back button, owned by the view so it can
            // keep keyboard focus independently of this responsive subtree.
            left: AppSpacing.md + AppSizes.minTouchTarget + AppSpacing.md,
            right: AppSpacing.lg,
            child: _bannerSlot(banner),
          ),
      ],
    );
  }

  /// The row reserved for the back button, owned by the view, and the
  /// saved-data notice. A wrapped notice makes the row taller.
  Widget _navigationRow() => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.md,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox.square(dimension: AppSizes.minTouchTarget),
        if (banner case final banner?) ...[
          const SizedBox(width: AppSpacing.md),
          Expanded(child: _bannerSlot(banner)),
        ],
      ],
    ),
  );

  Widget _bannerSlot(Widget banner) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
    child: Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: banner,
    ),
  );

  Widget _sideBySide(BuildContext context, double width) {
    // The same widget tree at every side-by-side width, so resizing between
    // 600 and 840 dp keeps the scroll position without a storage round trip.
    // Below 840 dp the cap is never reached, so the frame is the full width.
    final frameWidth = width.clamp(0, AppBreakpoints.maxDetailWidth).toDouble();
    final heroWidth = (frameWidth * PokemonDetailLayout.heroFraction).clamp(
      0,
      PokemonDetailLayout.maxHeroWidth,
    );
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
                        child: KeyedSubtree(
                          key: PokemonDetailLayout.scrollKey,
                          child: SingleChildScrollView(
                            key: _scrollViewKey,
                            primary: true,
                            padding: const EdgeInsets.only(top: AppSpacing.xxl),
                            child: content,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
