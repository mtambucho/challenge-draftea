import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';

/// The large "Pokédex" header of the list, as a pinned sliver that collapses
/// with the scroll (spec, F7 A4; `V2_Motion`, header collapse).
///
/// Expanded, it shows the badge and the 48 pt title. As the list scrolls,
/// the badge fades out over the first [AppMotion.headerBadgeFade] dp, the
/// title scales down to [collapsedTitleSize] and docks into a bar of at
/// least [collapsedHeight], and a 1 dp divider fades in. The refresh button
/// stays in the bar, so it can be reached from anywhere in the list.
///
/// Both heights are measured from the real text, so scaled text makes the
/// header taller instead of clipping it. With "reduce motion" on, nothing
/// scales or fades: the expanded header scrolls away and the bar appears
/// once it is gone.
class PokedexHeader extends StatefulWidget {
  const new({required this.showRefreshButton, super.key});

  final bool showRefreshButton;

  /// Height of the collapsed bar (`V2_List_Collapsed`).
  static const double collapsedHeight = 64;

  /// Size of the docked title (`V2_List_Collapsed`).
  static const double collapsedTitleSize = 22;

  static const double _badgeHeight = 24;

  @override
  State<PokedexHeader> createState() => _PokedexHeaderState();
}

class _PokedexHeaderState extends State<PokedexHeader> {
  _HeaderLayout? _layout;

  /// Measures the header for [width]. The sliver is laid out on every
  /// scroll frame; the text is measured again only when something it
  /// depends on changes.
  _HeaderLayout _layoutFor(BuildContext context, double width) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final key = (
      width: width,
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      titleStyle: _asDrawn(context, textTheme.displayMedium),
      badgeStyle: _asDrawn(context, textTheme.labelMedium),
      title: l10n.appTitle,
      badge: l10n.pokedexBadge.toUpperCase(),
      showRefreshButton: widget.showRefreshButton,
    );
    final cached = _layout;
    if (cached != null && cached.key == key) return cached;
    return _layout = _HeaderLayout.measure(key);
  }

  /// [style] as a `Text` draws it: over the default text style, and bold
  /// when the platform asks for bold text.
  static TextStyle _asDrawn(BuildContext context, TextStyle? style) {
    final drawn = DefaultTextStyle.of(context).style.merge(style);
    return MediaQuery.boldTextOf(context)
        ? drawn.merge(const TextStyle(fontWeight: FontWeight.bold))
        : drawn;
  }

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) => SliverPersistentHeader(
        pinned: true,
        delegate: _PokedexHeaderDelegate(
          layout: _layoutFor(context, constraints.crossAxisExtent),
          showRefreshButton: widget.showRefreshButton,
          reduceMotion: AppMotion.reduced(context),
        ),
      ),
    );
  }
}

typedef _HeaderLayoutKey = ({
  double width,
  TextScaler textScaler,
  TextDirection textDirection,
  TextStyle? titleStyle,
  TextStyle? badgeStyle,
  String title,
  String badge,
  bool showRefreshButton,
});

/// Where everything of the header sits, expanded and collapsed.
class _HeaderLayout {
  const new({
    required this.key,
    required this.inset,
    required this.badgeHeight,
    required this.titleWidth,
    required this.titleHeight,
    required this.titleScale,
    required this.expandedRowTop,
    required this.rowHeight,
    required this.maxExtent,
    required this.minExtent,
  });

  factory measure(_HeaderLayoutKey key) {
    final inset =
        ResponsiveSliverGrid.horizontalInset(key.width) + AppSpacing.xs;
    final content = math.max(0, key.width - 2 * inset).toDouble();
    final button = key.showRefreshButton
        ? AppSizes.minTouchTarget + AppSpacing.lg
        : 0.0;
    final titleWidth = math.max(0, content - button).toDouble();

    double height(String text, TextStyle? style, double maxWidth) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: key.textScaler,
        textDirection: key.textDirection,
      )..layout(maxWidth: maxWidth);
      final result = painter.height;
      painter.dispose();
      return result;
    }

    final badgeHeight = math.max(
      PokedexHeader._badgeHeight,
      height(key.badge, key.badgeStyle, content - 2 * AppSpacing.md) +
          2 * AppSpacing.xs,
    );
    final titleHeight = height(key.title, key.titleStyle, titleWidth);
    final buttonHeight = key.showRefreshButton ? AppSizes.minTouchTarget : 0.0;
    final rowHeight = math.max(titleHeight, buttonHeight);
    final expandedRowTop = AppSpacing.huge + badgeHeight + AppSpacing.md;
    final titleSize =
        key.titleStyle?.fontSize ?? PokedexHeader.collapsedTitleSize;
    final titleScale = math
        .min(1, PokedexHeader.collapsedTitleSize / titleSize)
        .toDouble();
    final minExtent = math.max(
      PokedexHeader.collapsedHeight,
      math.max(titleHeight * titleScale, buttonHeight) + 2 * AppSpacing.sm,
    );
    final maxExtent = math.max(
      minExtent,
      expandedRowTop + rowHeight + AppSpacing.xl,
    );
    return _HeaderLayout(
      key: key,
      inset: inset,
      badgeHeight: badgeHeight,
      titleWidth: titleWidth,
      titleHeight: titleHeight,
      titleScale: titleScale,
      expandedRowTop: expandedRowTop,
      rowHeight: rowHeight,
      maxExtent: maxExtent,
      minExtent: minExtent,
    );
  }

  final _HeaderLayoutKey key;
  final double inset;
  final double badgeHeight;
  final double titleWidth;
  final double titleHeight;

  /// Scale of the docked title.
  final double titleScale;
  final double expandedRowTop;
  final double rowHeight;
  final double maxExtent;
  final double minExtent;
}

class _PokedexHeaderDelegate extends SliverPersistentHeaderDelegate {
  const new({
    required this.layout,
    required this.showRefreshButton,
    required this.reduceMotion,
  });

  final _HeaderLayout layout;
  final bool showRefreshButton;
  final bool reduceMotion;

  /// The header glow: the accent at this opacity, fading out from the
  /// top-left corner.
  static const double _glowAlpha = 0.10;

  @override
  double get maxExtent => layout.maxExtent;

  @override
  double get minExtent => layout.minExtent;

  @override
  bool shouldRebuild(_PokedexHeaderDelegate oldDelegate) =>
      layout != oldDelegate.layout ||
      showRefreshButton != oldDelegate.showRefreshButton ||
      reduceMotion != oldDelegate.reduceMotion;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final range = maxExtent - minExtent;
    final progress = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    // With reduce motion the header does not morph: it is either expanded,
    // scrolling with the list, or docked.
    final docked = progress >= 1;
    final t = reduceMotion ? (docked ? 1.0 : 0.0) : progress;
    // Expanded, the row scrolls with the list only under reduce motion;
    // otherwise it slides into the bar.
    final scroll = reduceMotion && !docked ? shrinkOffset : 0.0;
    final badgeOpacity = reduceMotion
        ? 1 - t
        : 1 - (shrinkOffset / AppMotion.headerBadgeFade).clamp(0.0, 1.0);

    final scale = ui.lerpDouble(1, layout.titleScale, t)!;
    final expandedTitleTop =
        layout.expandedRowTop + (layout.rowHeight - layout.titleHeight) / 2;
    final dockedTitleTop =
        (minExtent - layout.titleHeight * layout.titleScale) / 2;
    final titleTop =
        ui.lerpDouble(expandedTitleTop, dockedTitleTop, t)! - scroll;
    final expandedButtonTop =
        layout.expandedRowTop +
        (layout.rowHeight - AppSizes.minTouchTarget) / 2;
    final dockedButtonTop = (minExtent - AppSizes.minTouchTarget) / 2;
    final buttonTop =
        ui.lerpDouble(expandedButtonTop, dockedButtonTop, t)! - scroll;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: palette.bg),
        Opacity(
          opacity: 1 - t,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.2,
                colors: [
                  palette.accent.withValues(alpha: _glowAlpha),
                  palette.bg.withValues(alpha: 0),
                ],
                stops: const [0, 0.6],
              ),
            ),
          ),
        ),
        Positioned(
          left: layout.inset,
          right: layout.inset,
          top: AppSpacing.huge - shrinkOffset,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Opacity(
              opacity: badgeOpacity,
              child: Container(
                key: const Key('pokedexHeader_badge'),
                constraints: BoxConstraints(minHeight: layout.badgeHeight),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.line),
                ),
                child: Text(
                  l10n.pokedexBadge.toUpperCase(),
                  style: textTheme.labelMedium?.copyWith(color: palette.accent),
                ),
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: layout.inset,
          top: titleTop,
          width: layout.titleWidth,
          child: Transform.scale(
            key: const Key('pokedexHeader_title'),
            scale: scale,
            alignment: AlignmentDirectional.topStart.resolve(
              Directionality.of(context),
            ),
            child: Semantics(
              header: true,
              child: Text(l10n.appTitle, style: textTheme.displayMedium),
            ),
          ),
        ),
        // The refresh button sits right of the title (`V2_List_Web`) and
        // stays in the bar.
        if (showRefreshButton)
          PositionedDirectional(
            end: layout.inset,
            top: buttonTop,
            child: const _RefreshButton(),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 1,
          child: Opacity(
            key: const Key('pokedexHeader_divider'),
            opacity: t,
            child: ColoredBox(color: palette.surface3),
          ),
        ),
      ],
    );
  }
}

/// The Web refresh button: a 48 dp circle with the refresh icon. While a
/// refresh is in flight it is disabled, is announced as "Refreshing" and
/// shows a small lime spinner instead of the icon (`V2_List_WebRefreshing`).
class _RefreshButton extends StatelessWidget {
  const new();

  static const double _progressSize = 20;
  static const double _progressStroke = 3;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isRefreshing = context.select<PokedexCubit, bool>(
      (cubit) => cubit.state.isRefreshing,
    );
    final label = isRefreshing ? l10n.refreshingLabel : l10n.refreshTooltip;
    // The label is merged into the button's own node, so a screen reader
    // reads one control with its name, also while it is disabled; the
    // tooltip only shows it.
    return MergeSemantics(
      child: Semantics(
        label: label,
        child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: _button(context, isRefreshing: isRefreshing),
        ),
      ),
    );
  }

  Widget _button(BuildContext context, {required bool isRefreshing}) {
    final palette = context.palette;
    return IconButton(
      onPressed: isRefreshing
          ? null
          : () => context.read<PokedexCubit>().refresh(),
      style: IconButton.styleFrom(
        backgroundColor: palette.surface2,
        foregroundColor: palette.text,
        disabledBackgroundColor: palette.surface2,
        disabledForegroundColor: palette.textTertiary,
        fixedSize: const Size.square(AppSizes.minTouchTarget),
        minimumSize: const Size.square(AppSizes.minTouchTarget),
        shape: const CircleBorder(),
      ),
      icon: isRefreshing
          ? SizedBox.square(
              dimension: _progressSize,
              child: CircularProgressIndicator(
                strokeWidth: _progressStroke,
                color: palette.accent,
                backgroundColor: palette.surface3,
                strokeCap: StrokeCap.round,
              ),
            )
          : const Icon(Icons.refresh),
    );
  }
}
