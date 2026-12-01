import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/api/models/pokemon_detail_response.dart'
    show pokemonStatNames;
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/repository/cache_mapping.dart';

import '../../helpers/pokemon_detail_fixture.dart';

void main() {
  final fetchedAt = DateTime.utc(2026, 12);
  final valid = CacheMapping.toCachedDetail(
    pokemonDetailFixture(),
    fetchedAt: fetchedAt,
  );

  CachedDetail withFields(Map<String, Object?> overrides, {int id = 25}) =>
      CachedDetail(
        id: id,
        fields: {...valid.fields, ...overrides},
        fetchedAt: fetchedAt,
      );

  group(CacheMapping, () {
    for (final field in ['heightMetres', 'weightKilograms']) {
      for (final value in [
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        test('rejects $field: $value', () {
          expect(
            CacheMapping.fromCachedDetail(withFields({field: value})),
            isNull,
          );
        });
      }
    }

    test('rejects a nonpositive id', () {
      for (final id in [0, -1]) {
        expect(CacheMapping.fromCachedDetail(withFields({}, id: id)), isNull);
      }
    });

    test('normalizes complete stats to display order', () {
      final saved = withFields({
        'stats': [
          for (final entry
              in pokemonDetailFixture().stats.entries.toList().reversed)
            {'name': entry.key, 'value': entry.value},
        ],
      });

      final detail = CacheMapping.fromCachedDetail(saved)!;
      expect(detail.stats.keys, pokemonStatNames);
      expect(detail, pokemonDetailFixture());
    });

    test('accepts zero measurements and stats, whole numeric measurements, '
        'empty abilities and null artwork', () {
      final saved = withFields({
        'heightMetres': 0,
        'weightKilograms': 0,
        'stats': [
          for (final name in pokemonStatNames) {'name': name, 'value': 0},
        ],
        'abilities': <Object?>[],
        'artworkUrl': null,
      });

      final detail = CacheMapping.fromCachedDetail(saved)!;
      expect(detail.heightMetres, 0.0);
      expect(detail.weightKilograms, 0.0);
      expect(detail.totalStats, 0);
      expect(detail.abilities, isEmpty);
      expect(detail.artworkUrl, isNull);
    });
  });
}
