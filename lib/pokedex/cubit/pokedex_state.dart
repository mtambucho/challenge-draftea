part of 'pokedex_cubit.dart';

/// Status of the first page, which decides what the whole screen shows.
enum PokedexStatus {
  /// Nothing requested yet.
  initial,

  /// First page on its way: skeletons.
  loading,

  /// First page failed and there is nothing to show: error with "Retry".
  failure,

  /// First page arrived. With no items it is the empty state.
  success,
}

/// Status of the request for the page after the loaded items.
enum PokedexNextPageStatus { idle, loading, failure }

/// State of the Pokédex list.
///
/// A single class instead of a sealed hierarchy: the loaded items survive
/// next-page errors and refreshes, so every status carries the same data.
final class PokedexState extends Equatable {
  const new({
    this.status = PokedexStatus.initial,
    this.items = const [],
    this.hasMore = true,
    this.nextOffset = 0,
    this.failure,
    this.nextPageStatus = PokedexNextPageStatus.idle,
    this.nextPageFailure,
    this.isRefreshing = false,
    this.refreshFailure,
    this.savedDataFailure,
  });

  final PokedexStatus status;

  /// Loaded items, in server order and without repeated ids.
  final List<PokemonListItem> items;

  /// Whether the server reported more pages. Only `next == null` ends the list.
  final bool hasMore;

  /// Offset of the next page. It advances only after a successful load, so a
  /// retry asks for the same page.
  final int nextOffset;

  /// Why the first page failed, when [status] is [PokedexStatus.failure].
  final LoadFailure? failure;

  final PokedexNextPageStatus nextPageStatus;

  /// Why the next page failed, when [nextPageStatus] is
  /// [PokedexNextPageStatus.failure].
  final LoadFailure? nextPageFailure;

  /// A refresh is in flight. The visible list stays while it lasts.
  final bool isRefreshing;

  /// Why the last refresh failed. Set when a refresh ends with an error and
  /// cleared when the next one starts; the view shows it as a notice.
  final LoadFailure? refreshFailure;

  /// Set when the items on screen are saved data shown because updating
  /// them failed; the view shows the saved-data banner for it. Only the
  /// repository with the cache (delivery 3, stage 2) reports saved data, so
  /// for now nothing sets it.
  final LoadFailure? savedDataFailure;

  bool get isEmpty => status == PokedexStatus.success && items.isEmpty;

  PokedexState copyWith({
    PokedexStatus? status,
    List<PokemonListItem>? items,
    bool? hasMore,
    int? nextOffset,
    LoadFailure? Function()? failure,
    PokedexNextPageStatus? nextPageStatus,
    LoadFailure? Function()? nextPageFailure,
    bool? isRefreshing,
    LoadFailure? Function()? refreshFailure,
    LoadFailure? Function()? savedDataFailure,
  }) {
    return PokedexState(
      status: status ?? this.status,
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      nextOffset: nextOffset ?? this.nextOffset,
      failure: failure != null ? failure() : this.failure,
      nextPageStatus: nextPageStatus ?? this.nextPageStatus,
      nextPageFailure: nextPageFailure != null
          ? nextPageFailure()
          : this.nextPageFailure,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      refreshFailure: refreshFailure != null
          ? refreshFailure()
          : this.refreshFailure,
      savedDataFailure: savedDataFailure != null
          ? savedDataFailure()
          : this.savedDataFailure,
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    hasMore,
    nextOffset,
    failure,
    nextPageStatus,
    nextPageFailure,
    isRefreshing,
    refreshFailure,
    savedDataFailure,
  ];
}
