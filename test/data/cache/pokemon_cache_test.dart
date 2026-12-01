import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/cache/pokemon_cache.dart' show openPokemonCache;
import 'package:sembast/sembast_memory.dart';

import 'helpers/entries.dart';

void main() {
  group(PokemonCache, () {
    late PokemonCache cache;

    setUp(() async => cache = await PokemonCache.openInMemory());
    tearDown(() async {
      try {
        await cache.close();
      } on PokemonCacheException {
        // Some tests close it themselves.
      }
    });

    group('readPage', () {
      test('returns null when the offset was never saved', () async {
        expect(await cache.readPage(0), isNull);
      });

      test('returns the saved items, hasMore and fetch time', () async {
        await cache.writePage(pageAt(40, hasMore: false));

        expect(await cache.readPage(40), pageAt(40, hasMore: false));
      });

      test(
        'returns the fetch time in UTC with millisecond precision',
        () async {
          final local = DateTime(2026, 11, 30, 9, 15, 0, 123, 456);
          await cache.writePage(pageAt(0, at: local));

          final saved = await cache.readPage(0);

          expect(saved!.fetchedAt.isUtc, isTrue);
          expect(
            saved.fetchedAt.millisecondsSinceEpoch,
            local.millisecondsSinceEpoch,
          );
        },
      );

      test('reads an empty last page', () async {
        final empty = CachedPage(
          offset: 1360,
          items: const [],
          hasMore: false,
          fetchedAt: fetchedAt,
        );
        await cache.writePage(empty);

        expect(await cache.readPage(1360), empty);
      });
    });

    group('writePage', () {
      test('replaces the page saved at the same offset', () async {
        await cache.writePage(pageAt(0));
        final newer = pageAt(0, at: fetchedAt.add(const Duration(days: 1)));

        await cache.writePage(newer);

        expect(await cache.readPage(0), newer);
      });

      test('keeps each offset separate', () async {
        await cache.writePage(pageAt(0));
        await cache.writePage(pageAt(40));

        expect(await cache.readPage(0), pageAt(0));
        expect(await cache.readPage(40), pageAt(40));
        expect(await cache.readPage(80), isNull);
      });

      test('rejects a negative offset', () {
        expect(cache.writePage(pageAt(-40)), throwsArgumentError);
      });
    });

    group('deletePage', () {
      test('removes only that offset', () async {
        await cache.writePage(pageAt(0));
        await cache.writePage(pageAt(40));

        await cache.deletePage(0);

        expect(await cache.readPage(0), isNull);
        expect(await cache.readPage(40), pageAt(40));
      });

      test('does nothing when the offset was never saved', () async {
        await expectLater(cache.deletePage(80), completes);
      });
    });

    group('readDetail', () {
      test('returns null when the id was never saved', () async {
        expect(await cache.readDetail(25), isNull);
      });

      test('returns the saved fields and fetch time', () async {
        await cache.writeDetail(detailOf(25));

        expect(await cache.readDetail(25), detailOf(25));
      });

      test('reads an id above 10000', () async {
        await cache.writeDetail(detailOf(10324));

        expect(await cache.readDetail(10324), detailOf(10324));
      });
    });

    group('writeDetail', () {
      test('replaces the detail saved with the same id', () async {
        await cache.writeDetail(detailOf(25));
        final newer = CachedDetail(
          id: 25,
          fields: const {'name': 'pikachu'},
          fetchedAt: fetchedAt.add(const Duration(days: 1)),
        );

        await cache.writeDetail(newer);

        expect(await cache.readDetail(25), newer);
      });

      test('rejects an id that is not positive', () {
        expect(cache.writeDetail(detailOf(0)), throwsArgumentError);
      });
    });

    group('deleteDetail', () {
      test('removes only that id', () async {
        await cache.writeDetail(detailOf(1));
        await cache.writeDetail(detailOf(4));

        await cache.deleteDetail(1);

        expect(await cache.readDetail(1), isNull);
        expect(await cache.readDetail(4), detailOf(4));
      });
    });

    group('key separation', () {
      test('a page offset and a detail id with the same number do not '
          'overwrite each other', () async {
        await cache.writePage(pageAt(40));
        await cache.writeDetail(detailOf(40));

        expect(await cache.readPage(40), pageAt(40));
        expect(await cache.readDetail(40), detailOf(40));
      });

      test('deleting a page keeps the detail with the same number', () async {
        await cache.writePage(pageAt(40));
        await cache.writeDetail(detailOf(40));

        await cache.deletePage(40);

        expect(await cache.readPage(40), isNull);
        expect(await cache.readDetail(40), detailOf(40));
      });

      test('deleting a detail keeps the page with the same number', () async {
        await cache.writePage(pageAt(40));
        await cache.writeDetail(detailOf(40));

        await cache.deleteDetail(40);

        expect(await cache.readDetail(40), isNull);
        expect(await cache.readPage(40), pageAt(40));
      });
    });

    group('clear', () {
      test('deletes every page and detail', () async {
        await cache.writePage(pageAt(0));
        await cache.writeDetail(detailOf(1));

        await cache.clear();

        expect(await cache.readPage(0), isNull);
        expect(await cache.readDetail(1), isNull);
      });
    });

    group('storage failures', () {
      test('throw PokemonCacheException after the database closed', () async {
        await cache.close();

        await expectLater(
          cache.writePage(pageAt(0)),
          throwsA(isA<PokemonCacheException>()),
        );
        await expectLater(
          cache.writeDetail(detailOf(1)),
          throwsA(isA<PokemonCacheException>()),
        );
        await expectLater(
          cache.readPage(0),
          throwsA(isA<PokemonCacheException>()),
        );
        await expectLater(
          cache.deleteDetail(1),
          throwsA(isA<PokemonCacheException>()),
        );
      });

      test('a detail field that is not storable throws '
          'PokemonCacheException', () async {
        final invalid = CachedDetail(
          id: 1,
          fields: {'when': DateTime.utc(2026)},
          fetchedAt: fetchedAt,
        );

        await expectLater(
          cache.writeDetail(invalid),
          throwsA(isA<PokemonCacheException>()),
        );
      });
    });
  });

  group('openPokemonCache', () {
    late DatabaseFactory factory;

    const current = PokemonCache.schemaVersion;

    setUp(() => factory = newDatabaseFactoryMemory());

    Future<PokemonCache> openAt(int version) => openPokemonCache(
      databaseFactory: factory,
      path: 'cache.db',
      schemaVersion: version,
    );

    Future<void> seed(int version) async {
      final cache = await openAt(version);
      await cache.writePage(pageAt(0));
      await cache.writeDetail(detailOf(1));
      await cache.close();
    }

    test('keeps the entries when the schema version is the same', () async {
      await seed(current);

      final cache = await openAt(current);

      expect(await cache.readPage(0), pageAt(0));
      expect(await cache.readDetail(1), detailOf(1));
      await cache.close();
    });

    test('deletes every entry when the schema version goes up', () async {
      await seed(current);

      final cache = await openAt(current + 1);

      expect(await cache.readPage(0), isNull);
      expect(await cache.readDetail(1), isNull);
      await cache.close();
    });

    test('deletes every entry when the schema version goes down', () async {
      await seed(current + 1);

      final cache = await openAt(current);

      expect(await cache.readPage(0), isNull);
      expect(await cache.readDetail(1), isNull);
      await cache.close();
    });

    test('stores entries normally after a version change', () async {
      await seed(current);
      final upgraded = await openAt(current + 1);
      await upgraded.writePage(pageAt(40));
      await upgraded.close();

      final reopened = await openAt(current + 1);

      expect(await reopened.readPage(40), pageAt(40));
      await reopened.close();
    });

    test('reads an entry that is not a map as missing', () async {
      final database = await factory.openDatabase(
        'cache.db',
        version: PokemonCache.schemaVersion,
      );
      await StoreRef<int, Object?>('pages').record(0).put(database, 'garbage');
      await StoreRef<int, Object?>('details').record(1).put(database, 42);
      await database.close();

      final cache = await openAt(PokemonCache.schemaVersion);

      expect(await cache.readPage(0), isNull);
      expect(await cache.readDetail(1), isNull);
      await cache.close();
    });

    test('reads an entry with a fetch time out of range as missing', () async {
      // One millisecond past the largest time a DateTime can hold.
      const outOfRange = 8640000000000001;
      final database = await factory.openDatabase(
        'cache.db',
        version: PokemonCache.schemaVersion,
      );
      await StoreRef<int, Object?>('pages').record(0).put(database, {
        'items': const <Object?>[],
        'hasMore': false,
        'fetchedAt': outOfRange,
      });
      await StoreRef<int, Object?>('details').record(1).put(database, {
        'fields': const <String, Object?>{},
        'fetchedAt': -outOfRange,
      });
      await database.close();

      final cache = await openAt(PokemonCache.schemaVersion);

      expect(await cache.readPage(0), isNull);
      expect(await cache.readDetail(1), isNull);
      await cache.close();
    });

    test('reads an entry with an unexpected shape as missing', () async {
      final database = await factory.openDatabase(
        'cache.db',
        version: PokemonCache.schemaVersion,
      );
      await intMapStoreFactory.store('pages').record(0).put(database, {
        'items': [
          {'id': '1', 'name': 'bulbasaur'},
        ],
        'hasMore': true,
        'fetchedAt': 0,
      });
      await intMapStoreFactory.store('details').record(1).put(database, {
        'fields': 'not a map',
        'fetchedAt': 0,
      });
      await database.close();

      final cache = await openAt(PokemonCache.schemaVersion);

      expect(await cache.readPage(0), isNull);
      expect(await cache.readDetail(1), isNull);
      await cache.close();
    });
  });
}
