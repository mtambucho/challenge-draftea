@TestOn('vm')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/cache/pokemon_cache.dart' show openPokemonCache;
import 'package:sembast/sembast_io.dart';

import 'helpers/entries.dart';

void main() {
  group('PokemonCache on a file', () {
    late Directory directory;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('pokemon_cache_');
    });
    tearDown(() => directory.delete(recursive: true));

    test('open creates the database file inside the directory', () async {
      final cache = await PokemonCache.open(
        directory: () async => directory.path,
      );
      await cache.writePage(pageAt(0));
      await cache.close();

      final file = File(p.join(directory.path, PokemonCache.databaseName));
      expect(file.existsSync(), isTrue);
    });

    test('a directory that cannot be resolved throws '
        'PokemonCacheException', () async {
      await expectLater(
        PokemonCache.open(directory: () async => throw StateError('no dir')),
        throwsA(isA<PokemonCacheException>()),
      );
    });

    test('entries survive closing and reopening the database', () async {
      final first = await PokemonCache.open(
        directory: () async => directory.path,
      );
      await first.writePage(pageAt(0));
      await first.writePage(pageAt(40, hasMore: false));
      await first.writeDetail(detailOf(25));
      await first.close();

      final second = await PokemonCache.open(
        directory: () async => directory.path,
      );

      expect(await second.readPage(0), pageAt(0));
      expect(await second.readPage(40), pageAt(40, hasMore: false));
      expect(await second.readDetail(25), detailOf(25));
      await second.close();
    });

    test('a deletion survives closing and reopening the database', () async {
      final first = await PokemonCache.open(
        directory: () async => directory.path,
      );
      await first.writeDetail(detailOf(25));
      await first.deleteDetail(25);
      await first.close();

      final second = await PokemonCache.open(
        directory: () async => directory.path,
      );

      expect(await second.readDetail(25), isNull);
      await second.close();
    });

    test('a schema version change deletes the saved file entries', () async {
      final path = p.join(directory.path, PokemonCache.databaseName);
      // Opens with the current schema version.
      final old = await openPokemonCache(
        databaseFactory: databaseFactoryIo,
        path: path,
      );
      await old.writePage(pageAt(0));
      await old.writeDetail(detailOf(25));
      await old.close();

      final upgraded = await openPokemonCache(
        databaseFactory: databaseFactoryIo,
        path: path,
        schemaVersion: PokemonCache.schemaVersion + 1,
      );

      expect(await upgraded.readPage(0), isNull);
      expect(await upgraded.readDetail(25), isNull);
      await upgraded.close();
    });
  });
}
