import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/not_found_view.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_content.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';

class PokemonDetailView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PokemonDetailCubit>().state;
    if (state is PokemonDetailNotFound) return const NotFoundView();
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            switch (state) {
              PokemonDetailLoading() => const PokemonDetailLoadingView(),
              PokemonDetailLoaded(:final pokemon, :final savedData) =>
                SingleChildScrollView(
                  child: Column(
                    children: [
                      PokemonDetailHero(pokemon: pokemon),
                      if (savedData != null) _SavedDataBanner(savedData),
                      PokemonDetailContent(pokemon: pokemon),
                    ],
                  ),
                ),
              PokemonDetailError(:final failure) => CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: StateView(
                      icon: switch (failure) {
                        PokemonDetailFailure.offline => Icons.wifi_off_rounded,
                        PokemonDetailFailure.noResponse =>
                          Icons.cloud_off_rounded,
                        PokemonDetailFailure.badResponse =>
                          Icons.warning_amber_rounded,
                      },
                      color: switch (failure) {
                        PokemonDetailFailure.offline => context.palette.warning,
                        PokemonDetailFailure.noResponse => context.palette.info,
                        PokemonDetailFailure.badResponse =>
                          context.palette.error,
                      },
                      title: switch (failure) {
                        PokemonDetailFailure.offline =>
                          context.l10n.detailOfflineTitle,
                        PokemonDetailFailure.noResponse =>
                          context.l10n.errorNoResponseTitle,
                        PokemonDetailFailure.badResponse =>
                          context.l10n.detailErrorTitle,
                      },
                      message: switch (failure) {
                        PokemonDetailFailure.offline =>
                          context.l10n.detailOfflineMessage,
                        PokemonDetailFailure.noResponse =>
                          context.l10n.errorNoResponseMessage,
                        PokemonDetailFailure.badResponse =>
                          context.l10n.detailErrorMessage,
                      },
                      action: (
                        label: context.l10n.retryButton,
                        icon: Icons.refresh_rounded,
                        onPressed: context.read<PokemonDetailCubit>().retry,
                      ),
                    ),
                  ),
                ],
              ),
              PokemonDetailNotFound() => const SizedBox.shrink(),
            },
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              child: IconButton.filled(
                tooltip: context.l10n.backToPokedex,
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(AppSizes.minTouchTarget),
                  backgroundColor: context.palette.bg.withValues(
                    alpha: _scrimAlpha,
                  ),
                  foregroundColor: context.palette.text,
                ),
                onPressed: () => context.goNamed(AppRoutes.pokedex),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // `color.heroScrim` in design/tokens.json.
  static const _scrimAlpha = 0.32;
}

/// The notice between the hero and the content when the detail is saved
/// data that could not be updated (spec, F3).
class _SavedDataBanner extends StatelessWidget {
  const new(this.savedData);

  final PokemonDetailSavedData savedData;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Same surface and side margins as the content below it.
    return ColoredBox(
      color: context.palette.surface1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: switch (savedData) {
          PokemonDetailSavedData.offline => NoticeBanner(
            icon: Icons.wifi_off_rounded,
            message: l10n.savedDataOffline,
          ),
          PokemonDetailSavedData.couldNotUpdate => NoticeBanner(
            icon: Icons.history_rounded,
            message: l10n.savedDataCouldNotUpdate,
          ),
        },
      ),
    );
  }
}
