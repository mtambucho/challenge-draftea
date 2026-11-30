import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_detail_state.dart';

class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  new({required this._repository, required this._classifier, required this.id})
    : super(const PokemonDetailLoading());

  final PokemonRepository _repository;
  final FailureClassifier _classifier;
  final int id;
  bool _loading = false;

  Future<void> load() async {
    if (_loading || isClosed) return;
    _loading = true;
    emit(const PokemonDetailLoading());
    try {
      final pokemon = await _repository.fetchPokemon(id);
      if (!isClosed) emit(PokemonDetailLoaded(pokemon));
    } on PokemonNotFoundException {
      if (!isClosed) emit(const PokemonDetailNotFound());
    } on PokemonRepositoryException catch (error) {
      final failure = await _classifier.classify(error);
      if (!isClosed) emit(PokemonDetailError(failure));
    } finally {
      _loading = false;
    }
  }

  Future<void> retry() async {
    if (state is PokemonDetailError) await load();
  }
}
