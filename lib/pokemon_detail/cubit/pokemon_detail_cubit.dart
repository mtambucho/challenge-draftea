import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokemon_detail_state.dart';

/// Loads the detail of one Pokémon (spec, F2 and F3).
///
/// An expired saved detail is shown at once and replaced when its update
/// arrives: by the fresh detail, by the same detail with the saved-data
/// notice if the update failed, or by "not found" after a 404. Nothing on
/// screen says an update is in progress.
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

  /// The results of the load in progress, cancelled by [close].
  StreamIterator<Fetched<PokemonDetail>>? _results;

  /// Loads the detail and, if it was expired, waits for its update. Calls
  /// while a load or its update is in progress are ignored.
  Future<void> load() async {
    if (_loading || isClosed) return;
    _loading = true;
    emit(const PokemonDetailLoading());
    try {
      final results = _results = StreamIterator(_repository.watchPokemon(id));
      var shown = false;
      while (await results.moveNext()) {
        final result = results.current;
        final staleBecause = result.staleBecause;
        final savedData = staleBecause == null
            ? null
            : await _classifier.savedDataNotice(staleBecause);
        if (isClosed) return;
        emit(PokemonDetailLoaded(result.value, savedData: savedData));
        shown = true;
      }
      // A stream that ends without a result is a bug, like an undeclared
      // error: the catch-all below reports it. After close, the stream ends
      // because it was cancelled.
      if (!shown && !isClosed) {
        throw StateError('The repository delivered no detail for $id.');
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
      _results = null;
    }
  }

  Future<void> retry() async {
    if (state is PokemonDetailError) await load();
  }

  /// Stops listening to an update in flight. It is not awaited: the
  /// request still completes in the repository, which saves its result.
  @override
  Future<void> close() {
    unawaited(_results?.cancel());
    return super.close();
  }
}
