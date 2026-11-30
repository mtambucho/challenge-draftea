import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/not_found_view.dart';

abstract final class AppRoutes {
  static const pokedex = 'pokedex';
  static const pokemonDetail = 'pokemonDetail';
}

GoRouter createAppRouter({String? initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  errorBuilder: (context, state) => const NotFoundView(),
  routes: [
    GoRoute(
      path: '/',
      name: AppRoutes.pokedex,
      builder: (context, state) => const PokedexPage(),
      routes: [
        GoRoute(
          path: 'pokemon/:id',
          name: AppRoutes.pokemonDetail,
          builder: (context, state) {
            final raw = state.pathParameters['id']!;
            final id = int.tryParse(raw);
            if (!RegExp(r'^\d+$').hasMatch(raw) || id == null || id <= 0) {
              return const NotFoundView();
            }
            return PokemonDetailPage(key: ValueKey(id), id: id);
          },
        ),
      ],
    ),
  ],
);
