import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The only place in `lib/` that creates the data clients.
void main() {
  final apiClient = PokemonApiClient();
  final repository = PokemonRepository(apiClient: apiClient);

  runApp(RepositoryProvider.value(value: repository, child: const App()));
}
