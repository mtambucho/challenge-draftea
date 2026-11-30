import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';

/// The large "Pokédex" header of the list. It scrolls with the content; the
/// collapsing version of the design is optional polish (spec, P6).
class PokedexHeader extends StatelessWidget {
  const new({required this.showRefreshButton, super.key});

  final bool showRefreshButton;

  /// The header glow: the accent at this opacity, fading out from the
  /// top-left corner.
  static const double _glowAlpha = 0.10;
  static const double _badgeHeight = 24;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return LayoutBuilder(
      builder: (context, constraints) {
        final inset =
            ResponsiveSliverGrid.horizontalInset(constraints.maxWidth) +
            AppSpacing.xs;
        return DecoratedBox(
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
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              inset,
              AppSpacing.huge,
              inset,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: _badgeHeight),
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
                    style: textTheme.labelMedium?.copyWith(
                      color: palette.accent,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                // The refresh button sits right of the title (`V2_List_Web`).
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.appTitle,
                          style: textTheme.displayMedium,
                        ),
                      ),
                    ),
                    if (showRefreshButton) ...[
                      const SizedBox(width: AppSpacing.lg),
                      const _RefreshButton(),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
