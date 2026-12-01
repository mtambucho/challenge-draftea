import 'package:pokemon_repository/pokemon_repository.dart';

/// The pages of the list loaded so far, in load order, and the items they
/// add up to: server order, without repeated ids (spec, F1).
///
/// Immutable. Each page keeps the items it contributed, so the update of a
/// page already on screen replaces exactly those, in place (spec, F3).
final class LoadedPages {
  /// No page loaded.
  const new() : _pages = const [];

  const new _(this._pages);

  /// The list after a first page with [items].
  factory first(List<PokemonListItem> items) =>
      const LoadedPages().appended(0, items);

  final List<({int offset, List<PokemonListItem> items})> _pages;

  /// Every loaded item, page after page.
  List<PokemonListItem> get items => [for (final page in _pages) ...page.items];

  /// How many items the pages add up to.
  int get length => _pages.fold(0, (sum, page) => sum + page.items.length);

  /// These pages followed by the page at [offset]. The [items] whose id is
  /// already in the list are left out.
  LoadedPages appended(int offset, List<PokemonListItem> items) {
    return LoadedPages._([
      ..._pages,
      (offset: offset, items: _unseen(items, elsewhereThan: offset)),
    ]);
  }

  /// These pages with the items of the page at [offset] replaced by
  /// [items], in the same place. The ones whose id is in another page are
  /// left out. A page that was never loaded changes nothing.
  LoadedPages replaced(int offset, List<PokemonListItem> items) {
    final kept = _unseen(items, elsewhereThan: offset);
    return LoadedPages._([
      for (final page in _pages)
        if (page.offset == offset) (offset: offset, items: kept) else page,
    ]);
  }

  /// [items] without repeats and without the ids of the pages other than
  /// the one at the offset [elsewhereThan].
  List<PokemonListItem> _unseen(
    List<PokemonListItem> items, {
    required int elsewhereThan,
  }) {
    final seen = {
      for (final page in _pages)
        if (page.offset != elsewhereThan)
          for (final item in page.items) item.id,
    };
    return [
      for (final item in items)
        if (seen.add(item.id)) item,
    ];
  }
}
