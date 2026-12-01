import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_detail_state.dart';

/// Loads the detail of one Pokémon (spec, F2 and F3).
///
/// Every failure goes through [FailureClassifier], which tells "offline"
/// from "can't reach the server".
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
      final result = await _repository.fetchPokemon(id);
      final staleBecause = result.staleBecause;
      final savedData = staleBecause == null
          ? null
          : await _classifier.savedDataNotice(staleBecause);
      if (!isClosed) {
        emit(PokemonDetailLoaded(result.value, savedData: savedData));
      }
    } on PokemonNotFoundException {
      if (!isClosed) emit(const PokemonDetailNotFound());
    } on PokemonRepositoryException catch (error) {
      final failure = await _classifier.classify(error);
      if (!isClosed) emit(PokemonDetailError(failure));
    } on Object catch (error, stackTrace) {
      // Not a declared repository error, so a bug: report it, even if the
      // user already left, and show an error instead of a screen that stays
      // loading.
      addError(error, stackTrace);
      if (!isClosed) emit(const PokemonDetailError(ServerFailure()));
    } finally {
      _loading = false;
    }
  }

  Future<void> retry() async {
    if (state is PokemonDetailError) await load();
  }
}
