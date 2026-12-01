import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/cubit/loaded_pages.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

List<PokemonListItem> _items(Iterable<int> ids) => [
  for (final id in ids) PokemonListItem(id: id, name: 'pokemon-$id'),
];

List<int> _ids(LoadedPages pages) => [for (final item in pages.items) item.id];

void main() {
  group(LoadedPages, () {
    test('starts with no items', () {
      expect(const LoadedPages().items, isEmpty);
      expect(const LoadedPages().length, 0);
    });

    group('first', () {
      test('holds the items of the first page, without repeated ids', () {
        final pages = LoadedPages.first(_items([1, 2, 2, 3]));

        expect(_ids(pages), [1, 2, 3]);
        expect(pages.length, 3);
      });
    });

    group('appended', () {
      test('adds the page after the loaded ones', () {
        final pages = LoadedPages.first(_items([1, 2]))
            .appended(40, _items([3, 4]));

        expect(_ids(pages), [1, 2, 3, 4]);
      });

      test('leaves out the ids already in the list', () {
        final pages = LoadedPages.first(_items([1, 2]))
            .appended(40, _items([2, 3]));

        expect(_ids(pages), [1, 2, 3]);
      });

      test('does not change the pages it was called on', () {
        final first = LoadedPages.first(_items([1, 2]));
        final both = first.appended(40, _items([3]));

        expect(_ids(first), [1, 2]);
        expect(_ids(both), [1, 2, 3]);
      });
    });

    group('replaced', () {
      final pages = LoadedPages.first(_items([1, 2]))
          .appended(40, _items([3, 4]))
          .appended(80, _items([5, 6]));

      test('replaces the items of a middle page in place', () {
        expect(_ids(pages.replaced(40, _items([7, 8]))), [1, 2, 7, 8, 5, 6]);
      });

      test('keeps the place when the page changes its number of items', () {
        expect(_ids(pages.replaced(0, _items([9]))), [9, 3, 4, 5, 6]);
        expect(_ids(pages.replaced(40, _items([7, 8, 9]))), [
          1,
          2,
          7,
          8,
          9,
          5,
          6,
        ]);
      });

      test('keeps the ids the page already had', () {
        expect(_ids(pages.replaced(40, _items([4, 3]))), [1, 2, 4, 3, 5, 6]);
      });

      test('leaves out the ids that are in another page', () {
        expect(_ids(pages.replaced(40, _items([1, 7, 6]))), [1, 2, 7, 5, 6]);
      });

      test('a later replacement still finds a page that shrank before', () {
        final shrunk = pages.replaced(0, _items([1]));

        expect(_ids(shrunk.replaced(40, _items([7]))), [1, 7, 5, 6]);
      });

      test('a page never loaded changes nothing', () {
        expect(_ids(pages.replaced(120, _items([7]))), [1, 2, 3, 4, 5, 6]);
      });
    });
  });
}
