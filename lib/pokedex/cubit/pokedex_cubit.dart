import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokedex_state.dart';

/// Loads the Pokédex list page by page (spec, F1).
///
/// Concurrency rules:
/// - there is never more than one page request at a time;
/// - a refresh invalidates every request in flight: their responses are
///   dropped. Each request remembers the [_generation] it started in and only
///   applies its result if no refresh happened since;
/// - "load more" while refreshing is ignored, not queued.
///
/// After a failure with no response it asks [NetworkStatus] whether the
/// system reports no network, to tell "offline" from "can't reach the
/// server" (spec, F3).
class PokedexCubit extends Cubit<PokedexState> {
  new({required this._repository, required this._networkStatus})
    : super(const PokedexState());

  final PokemonRepository _repository;
  final NetworkStatus _networkStatus;

  /// Bumped by every refresh to invalidate the requests in flight.
  int _generation = 0;

  /// Loads the first page, showing skeletons. Does nothing if it is already
  /// loading or if items are already loaded.
  Future<void> load() async {
    if (state.status == PokedexStatus.loading ||
        state.status == PokedexStatus.success) {
      return;
    }
    await _loadFirstPage(_generation);
  }

  /// Loads the page after the loaded items, when the user nears the end.
  ///
  /// Ignored while the first page is not loaded, while another page or a
  /// refresh is in flight, after a next-page error (that one waits for
  /// [retry]) and at the end of the list.
  Future<void> loadMore() async {
    if (state.status != PokedexStatus.success ||
        !state.hasMore ||
        state.isRefreshing ||
        state.nextPageStatus != PokedexNextPageStatus.idle) {
      return;
    }
    await _loadNextPage();
  }

  /// Retries what failed: the first page or the next one, with the same
  /// offset as the failed request.
  Future<void> retry() async {
    if (state.status == PokedexStatus.failure) {
      await _loadFirstPage(_generation);
    } else if (state.nextPageStatus == PokedexNextPageStatus.failure &&
        !state.isRefreshing) {
      await _loadNextPage();
    }
  }

  /// Asks the network for the first page again (pull-to-refresh, or the
  /// refresh button on Web). The returned future completes when it is done.
  ///
  /// With a list on screen, the list stays while the refresh runs, is
  /// replaced if it succeeds and is kept, with [PokedexState.refreshFailure],
  /// if it fails. Without a list, it is a first load that replaces the one
  /// in flight, if any. Calls while a refresh runs are ignored.
  Future<void> refresh() async {
    if (state.isRefreshing) return;
    final generation = ++_generation;

    if (state.status != PokedexStatus.success) {
      // Marked as a refresh so repeated calls are ignored until it ends: a
      // single refresh may replace the load in flight, but never pile up
      // requests.
      await _loadFirstPage(generation, forceRefresh: true, isRefreshing: true);
      return;
    }

    emit(
      state.copyWith(
        isRefreshing: true,
        refreshFailure: () => null,
        // The next-page request in flight, if any, was just invalidated.
        nextPageStatus: state.nextPageStatus == PokedexNextPageStatus.loading
            ? PokedexNextPageStatus.idle
            : null,
      ),
    );
    try {
      final result = await _repository.fetchPage(offset: 0, forceRefresh: true);
      if (result.staleBecause case final error?) {
        // The saved first page is not newer than the list on screen: the
        // refresh failed and the list stays.
        final failure = await _failureOf(error);
        if (generation != _generation) return;
        emit(
          state.copyWith(isRefreshing: false, refreshFailure: () => failure),
        );
        return;
      }
      if (generation != _generation) return;
      emit(
        PokedexState(
          status: PokedexStatus.success,
          items: _withoutRepeatedIds(const [], result.value.items),
          hasMore: result.value.hasMore,
          nextOffset: PokemonRepository.pageSize,
        ),
      );
    } on PokemonRepositoryException catch (error) {
      final failure = await _failureOf(error);
      if (generation != _generation) return;
      emit(state.copyWith(isRefreshing: false, refreshFailure: () => failure));
    }
  }

  Future<void> _loadFirstPage(
    int generation, {
    bool forceRefresh = false,
    bool isRefreshing = false,
  }) async {
    emit(
      PokedexState(status: PokedexStatus.loading, isRefreshing: isRefreshing),
    );
    try {
      final result = await _repository.fetchPage(
        offset: 0,
        forceRefresh: forceRefresh,
      );
      final savedData = await _savedDataOf(result);
      if (generation != _generation) return;
      emit(
        PokedexState(
          status: PokedexStatus.success,
          items: _withoutRepeatedIds(const [], result.value.items),
          hasMore: result.value.hasMore,
          nextOffset: PokemonRepository.pageSize,
          savedData: savedData,
        ),
      );
    } on PokemonRepositoryException catch (error) {
      final failure = await _failureOf(error);
      if (generation != _generation) return;
      emit(PokedexState(status: PokedexStatus.failure, failure: failure));
    }
  }

  Future<void> _loadNextPage() async {
    final generation = _generation;
    final offset = state.nextOffset;
    emit(
      state.copyWith(
        nextPageStatus: PokedexNextPageStatus.loading,
        nextPageFailure: () => null,
      ),
    );
    try {
      final result = await _repository.fetchPage(offset: offset);
      final savedData = await _savedDataOf(result);
      if (generation != _generation) return;
      emit(
        state.copyWith(
          items: _withoutRepeatedIds(state.items, result.value.items),
          hasMore: result.value.hasMore,
          nextOffset: offset + PokemonRepository.pageSize,
          nextPageStatus: PokedexNextPageStatus.idle,
          savedData: () => _noticeAfterNextPage(result, savedData),
        ),
      );
    } on PokemonRepositoryException catch (error) {
      final failure = await _failureOf(error);
      if (generation != _generation) return;
      emit(
        state.copyWith(
          nextPageStatus: PokedexNextPageStatus.failure,
          nextPageFailure: () => failure,
        ),
      );
    }
  }

  /// [current] followed by the items of [page] whose id is not there yet.
  static List<PokemonListItem> _withoutRepeatedIds(
    List<PokemonListItem> current,
    List<PokemonListItem> page,
  ) {
    final seen = {for (final item in current) item.id};
    return [
      ...current,
      for (final item in page)
        if (seen.add(item.id)) item,
    ];
  }

  /// The notice after a next page [result] whose own notice is
  /// [pageNotice]. The pages already on screen keep theirs, but a page that
  /// came from the network shows the device is no longer offline. A current
  /// page from the cache says nothing about the network.
  PokedexSavedData? _noticeAfterNextPage(
    Fetched<PokemonPage> result,
    PokedexSavedData? pageNotice,
  ) {
    if (pageNotice != null) return pageNotice;
    if (result.isFromCache) return state.savedData;
    return switch (state.savedData) {
      PokedexSavedData.offline => PokedexSavedData.couldNotUpdate,
      final current => current,
    };
  }

  /// The notice for [result], or null if its data is current.
  Future<PokedexSavedData?> _savedDataOf(Fetched<PokemonPage> result) async {
    return switch (result.staleBecause) {
      null => null,
      PokemonNoResponseException() when await _networkStatus.isOffline() =>
        PokedexSavedData.offline,
      _ => PokedexSavedData.couldNotUpdate,
    };
  }

  /// What the view shows for [error]. The network state is asked only after
  /// a failure with no response.
  Future<PokedexFailure> _failureOf(PokemonRepositoryException error) async {
    return switch (error) {
      PokemonNoResponseException() when await _networkStatus.isOffline() =>
        PokedexFailure.offline,
      PokemonNoResponseException() => PokedexFailure.noResponse,
      // The list has no "not found" state (that is F2): an unexpected 404
      // on the list endpoint is an error response like any other.
      PokemonBadResponseException() ||
      PokemonNotFoundException() => PokedexFailure.badResponse,
    };
  }
}
