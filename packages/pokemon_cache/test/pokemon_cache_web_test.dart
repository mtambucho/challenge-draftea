@TestOn('browser')
library;

import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_cache/src/pokemon_cache.dart' show openPokemonCache;
import 'package:sembast_web/sembast_web.dart';
import 'package:test/test.dart';

import 'helpers/entries.dart';

// Runs only in a browser: `fvm dart test -p chrome`. `make check` runs the VM
// suite, where this file is skipped.
void main() {
  group('PokemonCache on IndexedDB', () {
    setUp(() => databaseFactoryWeb.deleteDatabase(PokemonCache.databaseName));
    tearDown(
      () => databaseFactoryWeb.deleteDatabase(PokemonCache.databaseName),
    );

    test('entries survive closing and reopening the database', () async {
      final first = await PokemonCache.open();
      await first.writePage(pageAt(0));
      await first.writeDetail(detailOf(25));
      await first.close();

      final second = await PokemonCache.open();

      expect(await second.readPage(0), pageAt(0));
      expect(await second.readDetail(25), detailOf(25));
      await second.close();
    });

    test('a schema version change deletes the saved entries', () async {
      // Opens with the current schema version.
      final old = await openPokemonCache(
        databaseFactory: databaseFactoryWeb,
        path: PokemonCache.databaseName,
      );
      await old.writePage(pageAt(0));
      await old.writeDetail(detailOf(25));
      await old.close();

      final upgraded = await openPokemonCache(
        databaseFactory: databaseFactoryWeb,
        path: PokemonCache.databaseName,
        schemaVersion: PokemonCache.schemaVersion + 1,
      );

      expect(await upgraded.readPage(0), isNull);
      expect(await upgraded.readDetail(25), isNull);
      await upgraded.close();
    });
  });
}
