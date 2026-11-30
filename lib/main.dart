import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The only place in `lib/` that creates the data clients.
void main() {
  final apiClient = PokemonApiClient();
  final repository = PokemonRepository(apiClient: apiClient);
  final classifier = FailureClassifier(networkStatus: NetworkStatus());

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: classifier),
      ],
      child: const App(),
    ),
  );
}
