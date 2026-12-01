import 'package:equatable/equatable.dart';

/// A saved page of the list, keyed by its [offset].
final class CachedPage extends Equatable {
  /// Creates a saved page. [items] is copied to preserve immutability.
  new({
    required this.offset,
    required List<CachedPageItem> items,
    required this.hasMore,
    required this.fetchedAt,
  }) : items = List.unmodifiable(items);

  /// Offset of the first item. It is the key: the page size is fixed, so
  /// changing it is an incompatible schema change.
  final int offset;

  /// Items in the order the server returned them.
  final List<CachedPageItem> items;

  /// Whether the server reported a next page.
  final bool hasMore;

  /// When the page was fetched from the network. Stored with millisecond
  /// precision and returned in UTC.
  final DateTime fetchedAt;

  @override
  List<Object?> get props => [offset, items, hasMore, fetchedAt];
}

/// An item of a [CachedPage]: what the list needs to draw a card.
final class CachedPageItem extends Equatable {
  /// Creates an item.
  const new({required this.id, required this.name});

  /// Pokémon identifier.
  final int id;

  /// Unformatted remote name.
  final String name;

  @override
  List<Object?> get props => [id, name];
}
