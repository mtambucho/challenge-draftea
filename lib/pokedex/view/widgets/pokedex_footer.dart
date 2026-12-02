import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/failure/failure_view.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/cubit/pokedex_cubit.dart';

/// The bottom of the list: progress while the next page loads, or a notice
/// with "Retry" when it failed. The loaded items stay above it.
class PokedexFooter extends StatelessWidget {
  const new({super.key});

  static const double _minHeight = 72;
  static const double _progressSize = 28;
  static const double _progressStroke = 4;
  static const double _iconDisc = 40;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PokedexCubit>().state;
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final content = switch (state.nextPageStatus) {
      PokedexNextPageStatus.idle => const SizedBox.shrink(),
      PokedexNextPageStatus.loading => Semantics(
        liveRegion: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: _progressSize,
              child: CircularProgressIndicator(
                strokeWidth: _progressStroke,
                color: palette.accent,
                backgroundColor: palette.surface3,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              l10n.pokedexLoadingMore,
              style: textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
      PokedexNextPageStatus.failure => _failure(
        context,
        state.nextPageFailure!,
      ),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = ResponsiveSliverGrid.horizontalInset(
          constraints.maxWidth,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            inset,
            AppSpacing.md,
            inset,
            AppSpacing.xxl + bottomInset,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: state.nextPageStatus == PokedexNextPageStatus.idle
                  ? 0
                  : _minHeight,
            ),
            child: Center(child: content),
          ),
        );
      },
    );
  }

  Widget _failure(BuildContext context, LoadFailure failure) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface2,
        borderRadius: BorderRadius.circular(AppRadius.row),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: _iconDisc,
                height: _iconDisc,
                decoration: BoxDecoration(
                  color: failure.colorIn(palette),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  failure.icon,
                  size: _iconSize,
                  color: palette.onAccent,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pokedexLoadMoreErrorTitle,
                    // Not a theme slot: remapping bodyLarge would restyle
                    // every Material widget that reads it.
                    style: AppTextStyle.bodyStrong.copyWith(
                      color: palette.text,
                    ),
                  ),
                  Text(
                    switch (failure) {
                      OfflineFailure() => l10n.pokedexLoadMoreOfflineMessage,
                      NoResponseFailure() =>
                        l10n.pokedexLoadMoreNoResponseMessage,
                      ServerFailure() => l10n.pokedexLoadMoreErrorMessage,
                    },
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            PrimaryButton(
              compact: true,
              label: l10n.retryButton,
              onPressed: context.read<PokedexCubit>().retry,
            ),
          ],
        ),
      ),
    );
  }
}
