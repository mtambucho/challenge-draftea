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
              PokemonDetailLoaded(:final pokemon) => SingleChildScrollView(
                child: Column(
                  children: [
                    PokemonDetailHero(pokemon: pokemon),
                    PokemonDetailContent(pokemon: pokemon),
                  ],
                ),
              ),
              PokemonDetailError(:final noResponse) => CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: StateView(
                      icon: noResponse
                          ? Icons.cloud_off_rounded
                          : Icons.warning_amber_rounded,
                      color: noResponse
                          ? context.palette.info
                          : context.palette.error,
                      title: noResponse
                          ? context.l10n.errorNoResponseTitle
                          : context.l10n.detailErrorTitle,
                      message: noResponse
                          ? context.l10n.errorNoResponseMessage
                          : context.l10n.detailErrorMessage,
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
