import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

part 'pokedex_state.dart';

/// Loads the Pokédex list page by page (spec, F1).
///
/// Concurrency rules:
/// - there is never more than one page request at a time; the background
///   update of an expired saved page does not count (see below);
/// - a refresh invalidates every request in flight: their responses are
///   dropped. Each request remembers the [_generation] it started in and only
///   applies its result if no refresh happened since;
/// - "load more" while refreshing is ignored, not queued.
///
/// Stale-while-revalidate (spec, F3): an expired saved page, first or next,
/// is shown at once and the next page can be requested while the
/// repository updates it. When the update arrives, a fresh page replaces
/// the items that page put in the list, in place; a failed one sets the
/// saved-data notice. A refresh cancels the pending updates.
///
/// Every failure goes through [FailureClassifier], which tells "offline"
/// from "can't reach the server" (spec, F3).
class PokedexCubit extends Cubit<PokedexState> {
  new({required this._repository, required this._classifier})
    : super(const PokedexState());

  final PokemonRepository _repository;
  final FailureClassifier _classifier;

  /// Bumped by every refresh, and by [close], to invalidate the requests in
  /// flight.
  int _generation = 0;

  /// How many items each loaded page added to [PokedexState.items], by
  /// offset, in load order. A page's segment is found from the end of the
  /// list, so it stays right when an earlier page is replaced with a
  /// different number of items.
  final _pageLengths = <int, int>{};

  /// The page streams being listened to, cancelled by a refresh or [close].
  final _pending = <StreamIterator<Fetched<PokemonPage>>>{};

  /// Expired pages on screen whose update has not arrived yet.
  int _revalidating = 0;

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
    // Cancelling them leaves expired pages on screen with no outcome: if the
    // refresh fails too, they get the saved-data notice (spec, F3).
    final cancelsUpdates = _revalidating > 0;
    _cancelPending();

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
      // With forceRefresh the repository delivers a single result.
      final result = await _repository
          .watchPage(offset: 0, forceRefresh: true)
          .first;
      if (result.staleBecause case final error?) {
        // The saved first page is not newer than the list on screen: the
        // refresh failed and the list stays.
        final failure = await _classifier.classify(error);
        if (generation != _generation) return;
        emit(_refreshFailed(failure, cancelsUpdates: cancelsUpdates));
        return;
      }
      if (generation != _generation) return;
      final items = _withoutRepeatedIds(const [], result.value.items);
      _pageLengths
        ..clear()
        ..[0] = items.length;
      emit(
        PokedexState(
          status: PokedexStatus.success,
          items: items,
          hasMore: result.value.hasMore,
          nextOffset: PokemonRepository.pageSize,
        ),
      );
    } on Object catch (error, stackTrace) {
      final failure = await _failureOf(error, stackTrace);
      if (generation != _generation) return;
      emit(_refreshFailed(failure, cancelsUpdates: cancelsUpdates));
    }
  }

  /// The state after a refresh that failed with [failure]: the list stays.
  /// If the refresh cancelled the updates of expired pages on screen, those
  /// pages are saved data that could not be updated, so they get the notice
  /// unless one is already shown.
  PokedexState _refreshFailed(
    LoadFailure failure, {
    required bool cancelsUpdates,
  }) {
    return state.copyWith(
      isRefreshing: false,
      refreshFailure: () => failure,
      savedData: cancelsUpdates && state.savedData == null
          ? () => failure is OfflineFailure
                ? SavedDataNotice.offline
                : SavedDataNotice.couldNotUpdate
          : null,
    );
  }

  /// Stops listening to the pages in flight and to their updates.
  @override
  Future<void> close() {
    _generation++;
    _cancelPending();
    return super.close();
  }

  Future<void> _loadFirstPage(
    int generation, {
    bool forceRefresh = false,
    bool isRefreshing = false,
  }) async {
    emit(
      PokedexState(status: PokedexStatus.loading, isRefreshing: isRefreshing),
    );
    await _watchPage(
      offset: 0,
      generation: generation,
      forceRefresh: forceRefresh,
      show: (result, savedData) {
        final items = _withoutRepeatedIds(const [], result.value.items);
        _pageLengths
          ..clear()
          ..[0] = items.length;
        emit(
          PokedexState(
            status: PokedexStatus.success,
            items: items,
            hasMore: result.value.hasMore,
            nextOffset: PokemonRepository.pageSize,
            savedData: savedData,
          ),
        );
      },
      fail: (failure) =>
          emit(PokedexState(status: PokedexStatus.failure, failure: failure)),
    );
  }

  Future<void> _loadNextPage() async {
    final offset = state.nextOffset;
    emit(
      state.copyWith(
        nextPageStatus: PokedexNextPageStatus.loading,
        nextPageFailure: () => null,
      ),
    );
    await _watchPage(
      offset: offset,
      generation: _generation,
      show: (result, savedData) {
        final items = _withoutRepeatedIds(state.items, result.value.items);
        _pageLengths[offset] = items.length - state.items.length;
        emit(
          state.copyWith(
            items: items,
            hasMore: result.value.hasMore,
            nextOffset: offset + PokemonRepository.pageSize,
            nextPageStatus: PokedexNextPageStatus.idle,
            savedData: () => _noticeAfterPage(result, savedData),
          ),
        );
      },
      fail: (failure) => emit(
        state.copyWith(
          nextPageStatus: PokedexNextPageStatus.failure,
          nextPageFailure: () => failure,
        ),
      ),
    );
  }

  /// Listens to the page at [offset]: [show] applies its first result, or
  /// [fail] its failure, and an expired page then waits for its update
  /// ([_applyUpdate]). Nothing is applied after a refresh, which cancels
  /// the stream.
  Future<void> _watchPage({
    required int offset,
    required int generation,
    required void Function(Fetched<PokemonPage>, SavedDataNotice?) show,
    required void Function(LoadFailure) fail,
    bool forceRefresh = false,
  }) async {
    StreamIterator<Fetched<PokemonPage>>? results;
    try {
      final Fetched<PokemonPage> result;
      try {
        results = StreamIterator(
          _repository.watchPage(offset: offset, forceRefresh: forceRefresh),
        );
        _pending.add(results);
        if (!await results.moveNext()) {
          // Cancelled by a refresh. Otherwise the repository ended without
          // a result, which is a bug.
          if (generation != _generation) return;
          throw StateError('The repository delivered no page at $offset.');
        }
        result = results.current;
        final savedData = await _savedDataOf(result);
        if (generation != _generation) return;
        show(result, savedData);
      } on Object catch (error, stackTrace) {
        final failure = await _failureOf(error, stackTrace);
        if (generation != _generation) return;
        fail(failure);
        return;
      }
      if (result.isRevalidating) {
        _revalidating++;
        try {
          await _applyUpdate(results, generation: generation, offset: offset);
        } finally {
          _revalidating--;
        }
      }
    } finally {
      if (results != null) {
        _pending.remove(results);
        unawaited(results.cancel());
      }
    }
  }

  /// Applies the update of the expired page at [offset], already on
  /// screen: a fresh page replaces its items in place; a stale page, or an
  /// error, keeps them and sets the saved-data notice.
  ///
  /// An error is treated like a stale page because the page on screen is
  /// exactly that: saved data that could not be updated. The repository
  /// does not fail an update in practice (a 404 is the only error it lets
  /// through, and the list endpoint does not answer it); an undeclared
  /// error is also reported.
  Future<void> _applyUpdate(
    StreamIterator<Fetched<PokemonPage>> results, {
    required int generation,
    required int offset,
  }) async {
    Fetched<PokemonPage>? result;
    SavedDataNotice? notice;
    try {
      if (!await results.moveNext()) return;
      result = results.current;
      notice = await _savedDataOf(result);
    } on Object catch (error, stackTrace) {
      notice = await _noticeOf(error, stackTrace);
    }
    if (generation != _generation) return;
    if (result == null || notice != null) {
      emit(state.copyWith(savedData: () => notice));
      return;
    }
    emit(_withPageReplaced(offset, result));
  }

  /// The state with the items of the page at [offset] replaced by those of
  /// [result], in the same place. Items whose id is elsewhere in the list
  /// are dropped, so ids stay unique (spec, F1).
  PokedexState _withPageReplaced(int offset, Fetched<PokemonPage> result) {
    // Pages are loaded in order, so the pages from [offset] on are the
    // tail of the list.
    final tail = _pageLengths.entries
        .where((page) => page.key >= offset)
        .fold(0, (sum, page) => sum + page.value);
    final start = state.items.length - tail;
    final end = start + _pageLengths[offset]!;
    final before = state.items.sublist(0, start);
    final after = state.items.sublist(end);
    final seen = {
      for (final item in [...before, ...after]) item.id,
    };
    final segment = [
      for (final item in result.value.items)
        if (seen.add(item.id)) item,
    ];
    _pageLengths[offset] = segment.length;
    final isLastPage = offset + PokemonRepository.pageSize == state.nextOffset;
    // An update that ends the list also ends a failed request for the page
    // after it: there is nothing left to retry.
    final endsList = isLastPage && !result.value.hasMore;
    return state.copyWith(
      items: [...before, ...segment, ...after],
      hasMore: isLastPage ? result.value.hasMore : null,
      nextPageStatus: endsList ? PokedexNextPageStatus.idle : null,
      nextPageFailure: endsList ? () => null : null,
      savedData: () => _noticeAfterPage(result, null),
    );
  }

  void _cancelPending() {
    for (final results in _pending) {
      unawaited(results.cancel());
    }
    _pending.clear();
  }

  /// The failure shown for [error]. An error the repository does not
  /// declare is a bug: it is reported to the `BlocObserver` and shown as a
  /// server failure, so the screen never stays loading.
  Future<LoadFailure> _failureOf(Object error, StackTrace stackTrace) async {
    if (error is PokemonRepositoryException) {
      return await _classifier.classify(error);
    }
    addError(error, stackTrace);
    return const ServerFailure();
  }

  /// The saved-data notice for an update that failed with [error], with the
  /// same reporting rule as [_failureOf].
  Future<SavedDataNotice> _noticeOf(Object error, StackTrace stackTrace) async {
    if (error is PokemonRepositoryException) {
      return await _classifier.savedDataNotice(error);
    }
    addError(error, stackTrace);
    return SavedDataNotice.couldNotUpdate;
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

  /// The notice after a page [result] whose own notice is [pageNotice],
  /// for a next page or the update of a page already on screen. The pages
  /// on screen keep theirs, but a page that came from the network shows
  /// the device is no longer offline. A page from the cache, current or
  /// being updated, says nothing about the network.
  SavedDataNotice? _noticeAfterPage(
    Fetched<PokemonPage> result,
    SavedDataNotice? pageNotice,
  ) {
    if (pageNotice != null) return pageNotice;
    if (result.isFromCache) return state.savedData;
    return switch (state.savedData) {
      SavedDataNotice.offline => SavedDataNotice.couldNotUpdate,
      final current => current,
    };
  }

  /// The notice for [result], or null if its data is current.
  Future<SavedDataNotice?> _savedDataOf(Fetched<PokemonPage> result) async {
    final error = result.staleBecause;
    return error == null ? null : await _classifier.savedDataNotice(error);
  }
}
