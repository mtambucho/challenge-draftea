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

/// Why a request failed, as far as the view needs to know (spec, F3).
enum PokedexFailure {
  /// No response, and the system reports that the device has no network.
  offline,

  /// No response, with a network available: connection error or timeout.
  /// Not "offline".
  noResponse,

  /// The server answered with an error or with an invalid body.
  badResponse,
}

/// Why the list shows saved data that could not be updated (spec, F3).
enum PokedexSavedData {
  /// The update got no response and the system reports no network.
  offline,

  /// Any other failure: no response with a network, server error or
  /// invalid response.
  couldNotUpdate,
}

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
    this.savedData,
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
  final PokedexFailure? failure;

  final PokedexNextPageStatus nextPageStatus;

  /// Why the next page failed, when [nextPageStatus] is
  /// [PokedexNextPageStatus.failure].
  final PokedexFailure? nextPageFailure;

  /// A refresh is in flight. The visible list stays while it lasts.
  final bool isRefreshing;

  /// Why the last refresh failed. Set when a refresh ends with an error and
  /// cleared when the next one starts; the view shows it as a notice.
  final PokedexFailure? refreshFailure;

  /// Set when some loaded page is saved data that could not be updated; the
  /// view shows a banner. Cleared by a successful refresh. "Offline" turns
  /// into "couldn't update" once a page arrives from the network.
  final PokedexSavedData? savedData;

  bool get isEmpty => status == PokedexStatus.success && items.isEmpty;

  PokedexState copyWith({
    PokedexStatus? status,
    List<PokemonListItem>? items,
    bool? hasMore,
    int? nextOffset,
    PokedexFailure? Function()? failure,
    PokedexNextPageStatus? nextPageStatus,
    PokedexFailure? Function()? nextPageFailure,
    bool? isRefreshing,
    PokedexFailure? Function()? refreshFailure,
    PokedexSavedData? Function()? savedData,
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
      savedData: savedData != null ? savedData() : this.savedData,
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
    savedData,
  ];
}
