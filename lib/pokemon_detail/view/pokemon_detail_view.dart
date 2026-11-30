import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/app/failure/failure.dart';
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
              PokemonDetailLoaded(:final pokemon) => SingleChildScrollView(
                child: Column(
                  children: [
                    PokemonDetailHero(pokemon: pokemon),
                    PokemonDetailContent(pokemon: pokemon),
                  ],
                ),
              ),
              PokemonDetailError(:final failure) => CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: StateView(
                      icon: failure.icon,
                      color: failure.colorIn(context.palette),
                      title: switch (failure) {
                        OfflineFailure() => context.l10n.detailOfflineTitle,
                        NoResponseFailure() =>
                          context.l10n.errorNoResponseTitle,
                        ServerFailure() => context.l10n.detailErrorTitle,
                      },
                      message: switch (failure) {
                        OfflineFailure() => context.l10n.detailOfflineMessage,
                        NoResponseFailure() =>
                          context.l10n.errorNoResponseMessage,
                        ServerFailure() => context.l10n.detailErrorMessage,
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
            // The saved-data banner is a pill on the hero, right of the back
            // button (`V2_S_Detail_OfflineBanner`).
            Positioned(
              top: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.lg,
              child: Row(
                children: [
                  IconButton.filled(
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
                  if (state case PokemonDetailLoaded(
                    savedDataFailure: final failure?,
                  )) ...[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: SavedDataFailureBanner(failure: failure)),
                  ],
                ],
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
