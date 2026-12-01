import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_detail_state.dart';

/// Loads the detail of one Pokémon (spec, F2 and F3).
///
/// After a failure with no response it asks [NetworkStatus] whether the
/// system reports no network, to tell "offline" from "can't reach the
/// server".
class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  new({
    required this._repository,
    required this._networkStatus,
    required this.id,
  }) : super(const PokemonDetailLoading());

  final PokemonRepository _repository;
  final NetworkStatus _networkStatus;
  final int id;
  bool _loading = false;

  Future<void> load() async {
    if (_loading || isClosed) return;
    _loading = true;
    emit(const PokemonDetailLoading());
    try {
      final result = await _repository.fetchPokemon(id);
      final savedData = switch (result.staleBecause) {
        null => null,
        PokemonNoResponseException() when await _networkStatus.isOffline() =>
          PokemonDetailSavedData.offline,
        _ => PokemonDetailSavedData.couldNotUpdate,
      };
      if (!isClosed) {
        emit(PokemonDetailLoaded(result.value, savedData: savedData));
      }
    } on PokemonRepositoryException catch (error) {
      final state = switch (error) {
        PokemonNotFoundException() => const PokemonDetailNotFound(),
        PokemonNoResponseException() when await _networkStatus.isOffline() =>
          const PokemonDetailError(PokemonDetailFailure.offline),
        PokemonNoResponseException() => const PokemonDetailError(
          PokemonDetailFailure.noResponse,
        ),
        PokemonBadResponseException() => const PokemonDetailError(
          PokemonDetailFailure.badResponse,
        ),
      };
      if (!isClosed) emit(state);
    } finally {
      _loading = false;
    }
  }

  Future<void> retry() async {
    if (state is PokemonDetailError) await load();
  }
}
