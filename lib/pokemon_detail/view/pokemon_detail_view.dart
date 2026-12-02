import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/failure/failure_view.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/not_found_view.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_content.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_layout.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';

class PokemonDetailView extends StatefulWidget {
  const new({super.key});

  @override
  State<PokemonDetailView> createState() => _PokemonDetailViewState();
}

class _PokemonDetailViewState extends State<PokemonDetailView> {
  // One key per page for the artwork square, so it is the same element in
  // loading and loaded, stacked or side by side, and the Pokéball waiting in
  // it does not start over.
  final GlobalKey _artworkKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PokemonDetailCubit>().state;
    if (state is PokemonDetailNotFound) return const NotFoundView();
    final artworkKey = _artworkKey;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              switch (state) {
                PokemonDetailLoading() => PokemonDetailLayout(
                  hero: ({required sideBySide}) => PokemonDetailLoadingHero(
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
              // Keep the back button mounted across states and breakpoints so
              // keyboard focus survives loading, errors and window resizing.
              // It follows the centred frame of the layout; the error state
              // has no frame and keeps it at the edge of the window.
              Positioned(
                top: AppSpacing.md,
                left:
                    AppSpacing.md +
                    (state is PokemonDetailError
                        ? 0
                        : (constraints.maxWidth - AppBreakpoints.maxDetailWidth)
                                  .clamp(0, double.infinity) /
                              2),
                child: const DetailBackButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
