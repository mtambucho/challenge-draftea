import 'package:pokemon_cache/pokemon_cache.dart';

/// A fixed fetch time in UTC with millisecond precision, as it is read back.
final fetchedAt = DateTime.utc(2026, 11, 30, 12, 30, 15, 250);

CachedPage pageAt(int offset, {bool hasMore = true, DateTime? at}) {
  return CachedPage(
    offset: offset,
    items: [
      CachedPageItem(id: offset + 1, name: 'pokemon-${offset + 1}'),
      CachedPageItem(id: offset + 2, name: 'pokemon-${offset + 2}'),
    ],
    hasMore: hasMore,
    fetchedAt: at ?? fetchedAt,
  );
}

CachedDetail detailOf(int id, {DateTime? at}) {
  return CachedDetail(
    id: id,
    fields: {
      'name': 'pokemon-$id',
      'heightMetres': 0.7,
      // A whole double: dart2wasm reads it back from IndexedDB as an int.
      'weightKilograms': 1.0,
      'types': const ['grass', 'poison'],
      'stats': const {'hp': 45, 'attack': 49},
      'abilities': const [
        {'name': 'overgrow', 'isHidden': false},
        {'name': 'chlorophyll', 'isHidden': true},
      ],
      'artworkUrl': null,
    },
    fetchedAt: at ?? fetchedAt,
  );
}
