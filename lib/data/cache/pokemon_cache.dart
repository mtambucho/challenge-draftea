import 'package:pokedex/data/cache/models/cached_detail.dart';
import 'package:pokedex/data/cache/models/cached_page.dart';
import 'package:pokedex/data/cache/platform/database_factory.dart';
import 'package:pokedex/data/cache/pokemon_cache_exception.dart';
import 'package:sembast/sembast_memory.dart';

/// Local storage for list pages (by offset) and details (by id).
///
/// Every operation throws only [PokemonCacheException]. A saved entry that
/// does not have the expected shape reads as missing.
class PokemonCache {
  new _(this._database);

  /// Version of the stored format. Raise it on every incompatible change
  /// (for example, the page size or the shape of the detail fields): opening
  /// a database with another version deletes every entry (spec, F3; D17).
  /// Adding an optional field with a default value is compatible.
  static const schemaVersion = 1;

  /// File name on iOS and Android; IndexedDB database name on Web.
  static const databaseName = 'pokemon_cache.db';

  /// Opens the database for the current platform.
  ///
  /// On iOS and Android it is a file inside the directory that [directory]
  /// resolves (the app passes `path_provider`). On Web it is IndexedDB and
  /// [directory] is never called, so the app does not need to check the
  /// platform.
  static Future<PokemonCache> open({
    required Future<String> Function() directory,
  }) async {
    final path = await _guard(
      () => platformDatabasePath(directory, databaseName),
    );
    return await openPokemonCache(
      databaseFactory: platformDatabaseFactory,
      path: path,
    );
  }

  /// Opens an empty database that lives only in memory: for tests, and as
  /// the fallback when the platform storage cannot be opened.
  static Future<PokemonCache> openInMemory() {
    return openPokemonCache(
      databaseFactory: newDatabaseFactoryMemory(),
      path: databaseName,
    );
  }

  // Values are read as Object? so that a record that is not a map reads as
  // missing instead of failing a cast.
  static final StoreRef<int, Object?> _pages = StoreRef('pages');
  static final StoreRef<int, Object?> _details = StoreRef('details');

  final Database _database;

  /// The saved page at [offset], or null if there is none.
  Future<CachedPage?> readPage(int offset) async {
    final value = await _guard(() => _pages.record(offset).get(_database));
    return value == null ? null : _decodePage(offset, value);
  }

  /// Saves [page], replacing any page at the same offset.
  Future<void> writePage(CachedPage page) async {
    if (page.offset < 0) {
      throw ArgumentError.value(page.offset, 'offset', 'must not be negative');
    }
    await _guard(
      () => _pages.record(page.offset).put(_database, {
        'items': [
          for (final item in page.items) {'id': item.id, 'name': item.name},
        ],
        'hasMore': page.hasMore,
        'fetchedAt': page.fetchedAt.millisecondsSinceEpoch,
      }),
    );
  }

  /// Deletes the page at [offset]. Does nothing if there is none.
  Future<void> deletePage(int offset) {
    return _guard(() => _pages.record(offset).delete(_database));
  }

  /// The saved detail of [id], or null if there is none.
  Future<CachedDetail?> readDetail(int id) async {
    final value = await _guard(() => _details.record(id).get(_database));
    return value == null ? null : _decodeDetail(id, value);
  }

  /// Saves [detail], replacing any detail with the same id.
  Future<void> writeDetail(CachedDetail detail) async {
    if (detail.id <= 0) {
      throw ArgumentError.value(detail.id, 'id', 'must be positive');
    }
    await _guard(
      () => _details.record(detail.id).put(_database, {
        'fields': detail.fields,
        'fetchedAt': detail.fetchedAt.millisecondsSinceEpoch,
      }),
    );
  }

  /// Deletes the detail of [id]. Does nothing if there is none.
  Future<void> deleteDetail(int id) {
    return _guard(() => _details.record(id).delete(_database));
  }

  /// Deletes every page and detail, both or neither.
  Future<void> clear() => _guard(() => _database.transaction(_clearStores));

  /// Closes the database. The cache cannot be used afterwards.
  Future<void> close() => _guard(_database.close);

  static Future<void> _clearStores(DatabaseClient client) async {
    await _pages.delete(client);
    await _details.delete(client);
  }

  static Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on PokemonCacheException {
      rethrow;
    } on Object catch (error) {
      throw PokemonCacheException(error);
    }
  }

  static CachedPage? _decodePage(int offset, Object value) {
    if (value is! Map<String, Object?>) return null;
    final items = value['items'];
    final hasMore = value['hasMore'];
    final fetchedAt = _decodeTime(value['fetchedAt']);
    if (items is! List || hasMore is! bool || fetchedAt == null) return null;
    final decoded = <CachedPageItem>[];
    for (final item in items) {
      if (item is! Map) return null;
      final id = item['id'];
      final name = item['name'];
      if (id is! int || name is! String) return null;
      decoded.add(CachedPageItem(id: id, name: name));
    }
    return CachedPage(
      offset: offset,
      items: decoded,
      hasMore: hasMore,
      fetchedAt: fetchedAt,
    );
  }

  static CachedDetail? _decodeDetail(int id, Object value) {
    if (value is! Map<String, Object?>) return null;
    final fields = value['fields'];
    final fetchedAt = _decodeTime(value['fetchedAt']);
    if (fields is! Map<String, Object?> || fetchedAt == null) return null;
    return CachedDetail(id: id, fields: fields, fetchedAt: fetchedAt);
  }

  /// The largest distance from the epoch a [DateTime] can hold.
  static const _maxMilliseconds = 8640000000000000;

  static DateTime? _decodeTime(Object? value) =>
      value is int && value.abs() <= _maxMilliseconds
      ? DateTime.fromMillisecondsSinceEpoch(value, isUtc: true)
      : null;
}

/// Opens the cache at [path] with [databaseFactory] and [schemaVersion].
///
/// If the stored version differs from [schemaVersion], in either direction,
/// every entry is deleted before the cache is returned. Not exported: the
/// app uses [PokemonCache.open]; tests use it to simulate a version change.
Future<PokemonCache> openPokemonCache({
  required DatabaseFactory databaseFactory,
  required String path,
  int schemaVersion = PokemonCache.schemaVersion,
}) async {
  final database = await PokemonCache._guard(
    () => databaseFactory.openDatabase(
      path,
      version: schemaVersion,
      onVersionChanged: (database, oldVersion, newVersion) async {
        // Version 0 means a new database: there is nothing to delete.
        if (oldVersion != 0) await PokemonCache._clearStores(database);
      },
    ),
  );
  return PokemonCache._(database);
}
