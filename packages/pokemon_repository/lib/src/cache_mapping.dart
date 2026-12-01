import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/src/models/pokemon_detail.dart';
import 'package:pokemon_repository/src/models/pokemon_list_item.dart';
import 'package:pokemon_repository/src/models/pokemon_page.dart';

/// Conversions between the domain models and what `pokemon_cache` stores.
///
/// The shape of the detail fields is part of the stored format: an
/// incompatible change must raise `PokemonCache.schemaVersion`.
abstract final class CacheMapping {
  /// [page] as the cache stores it, keyed by [offset].
  static CachedPage toCachedPage(
    PokemonPage page, {
    required int offset,
    required DateTime fetchedAt,
  }) {
    return CachedPage(
      offset: offset,
      items: [
        for (final item in page.items)
          CachedPageItem(id: item.id, name: item.name),
      ],
      hasMore: page.hasMore,
      fetchedAt: fetchedAt,
    );
  }

  /// The domain page of a saved [page].
  static PokemonPage fromCachedPage(CachedPage page) {
    return PokemonPage(
      items: [
        for (final item in page.items)
          PokemonListItem(id: item.id, name: item.name),
      ],
      hasMore: page.hasMore,
    );
  }

  /// The displayed fields of [detail] (decision D4), as JSON-compatible
  /// values.
  static CachedDetail toCachedDetail(
    PokemonDetail detail, {
    required DateTime fetchedAt,
  }) {
    return CachedDetail(
      id: detail.id,
      fields: {
        'name': detail.name,
        'heightMetres': detail.heightMetres,
        'weightKilograms': detail.weightKilograms,
        'types': detail.types,
        // A list keeps the display order of the stats explicit.
        'stats': [
          for (final MapEntry(:key, :value) in detail.stats.entries)
            {'name': key, 'value': value},
        ],
        'abilities': [
          for (final ability in detail.abilities)
            {'name': ability.name, 'isHidden': ability.isHidden},
        ],
        'artworkUrl': detail.artworkUrl,
        'animatedArtworkUrl': detail.animatedArtworkUrl,
      },
      fetchedAt: fetchedAt,
    );
  }

  /// The domain detail of a saved [detail], or null if its fields do not
  /// have the expected shape.
  static PokemonDetail? fromCachedDetail(CachedDetail detail) {
    final fields = detail.fields;
    final name = fields['name'];
    final height = fields['heightMetres'];
    final weight = fields['weightKilograms'];
    final types = fields['types'];
    final stats = fields['stats'];
    final abilities = fields['abilities'];
    final artworkUrl = fields['artworkUrl'];
    // Optional: details saved before it existed do not have it (D4).
    final animated = fields['animatedArtworkUrl'];
    if (name is! String ||
        // Numbers are read as num: a whole double can come back as an int.
        height is! num ||
        weight is! num ||
        types is! List ||
        stats is! List ||
        abilities is! List ||
        (artworkUrl != null && artworkUrl is! String)) {
      return null;
    }

    final typeNames = <String>[];
    for (final type in types) {
      if (type is! String) return null;
      typeNames.add(type);
    }
    final statValues = <String, int>{};
    for (final stat in stats) {
      if (stat is! Map) return null;
      final statName = stat['name'];
      final value = stat['value'];
      if (statName is! String || value is! int) return null;
      statValues[statName] = value;
    }
    final abilityList = <PokemonAbility>[];
    for (final ability in abilities) {
      if (ability is! Map) return null;
      final abilityName = ability['name'];
      final isHidden = ability['isHidden'];
      if (abilityName is! String || isHidden is! bool) return null;
      abilityList.add(PokemonAbility(name: abilityName, isHidden: isHidden));
    }

    return PokemonDetail(
      id: detail.id,
      name: name,
      heightMetres: height.toDouble(),
      weightKilograms: weight.toDouble(),
      types: typeNames,
      stats: statValues,
      abilities: abilityList,
      artworkUrl: artworkUrl as String?,
      animatedArtworkUrl: animated is String ? animated : null,
    );
  }
}
