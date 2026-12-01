import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/not_found_view.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_content.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_layout.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';

class PokemonDetailView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<PokemonDetailCubit>();
    final state = cubit.state;
    if (state is PokemonDetailNotFound) return const NotFoundView();
    // One key per page for the slot where the sprite's flight lands, so the
    // slot is the same element in loading and loaded, stacked or side by
    // side, and a flight in progress keeps its destination.
    final artworkKey = GlobalObjectKey(cubit);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            switch (state) {
              // Loading and loaded share the layout widget at this position,
              // so the back button is updated in place, not replaced, and a
              // keyboard user keeps focus on it when the data arrives.
              PokemonDetailLoading() => PokemonDetailLayout(
                hero: ({required sideBySide}) => PokemonDetailLoadingHero(
                  id: cubit.id,
                  sideBySide: sideBySide,
                  artworkKey: artworkKey,
                ),
                content: const PokemonDetailLoadingContent(),
              ),
              PokemonDetailLoaded(:final pokemon, :final savedData) =>
                PokemonDetailLayout(
                  hero: ({required sideBySide}) => sideBySide
                      ? PokemonDetailSideHero(
                          pokemon: pokemon,
                          artworkKey: artworkKey,
                        )
                      : PokemonDetailHero(
                          pokemon: pokemon,
                          artworkKey: artworkKey,
                        ),
                  content: PokemonDetailContent(pokemon: pokemon),
                  banner: savedData == null
                      ? null
                      : SavedDataNoticeBanner(notice: savedData),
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
            // Loading and loaded place the back button in their layout.
            if (state is PokemonDetailError)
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
