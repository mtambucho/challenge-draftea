import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_detail_state.dart';

class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  new({required this._repository, required this.id})
    : super(const PokemonDetailLoading());

  final PokemonRepository _repository;
  final int id;
  bool _loading = false;

  Future<void> load() async {
    if (_loading || isClosed) return;
    _loading = true;
    emit(const PokemonDetailLoading());
    try {
      final pokemon = await _repository.fetchPokemon(id);
      if (!isClosed) emit(PokemonDetailLoaded(pokemon));
    } on PokemonRepositoryException catch (error) {
      if (!isClosed) {
        emit(switch (error) {
          PokemonNotFoundException() => const PokemonDetailNotFound(),
          PokemonNoResponseException() => const PokemonDetailError(
            noResponse: true,
          ),
          PokemonBadResponseException() => const PokemonDetailError(
            noResponse: false,
          ),
        });
      }
    } finally {
      _loading = false;
    }
  }

  Future<void> retry() async {
    if (state is PokemonDetailError) await load();
  }
}
