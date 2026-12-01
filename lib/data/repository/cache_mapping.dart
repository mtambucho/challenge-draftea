import 'package:pokedex/data/api/models/pokemon_detail_response.dart'
    show pokemonStatNames;
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/repository/models/pokemon_detail.dart';
import 'package:pokedex/data/repository/models/pokemon_list_item.dart';
import 'package:pokedex/data/repository/models/pokemon_page.dart';

/// Conversions between the domain models and what `lib/data/cache/` stores.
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

  /// The displayed fields of [detail], as JSON-compatible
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
  /// satisfy the same required-data invariants as a network response.
  /// A corrupt entry must never become either a fresh result or a stale
  /// fallback: returning null makes the repository treat it as a cache miss.
  static PokemonDetail? fromCachedDetail(CachedDetail detail) {
    final fields = detail.fields;
    final name = fields['name'];
    final height = fields['heightMetres'];
    final weight = fields['weightKilograms'];
    final types = fields['types'];
    final stats = fields['stats'];
    final abilities = fields['abilities'];
    final artworkUrl = fields['artworkUrl'];
    // Optional: details saved before it existed do not have it.
    final animated = fields['animatedArtworkUrl'];
    if (detail.id <= 0 ||
        name is! String ||
        name.trim().isEmpty ||
        // Numbers are read as num: a whole double can come back as an int.
        height is! num ||
        !height.isFinite ||
        height < 0 ||
        weight is! num ||
        !weight.isFinite ||
        weight < 0 ||
        types is! List ||
        types.isEmpty ||
        stats is! List ||
        abilities is! List ||
        (artworkUrl != null && artworkUrl is! String)) {
      return null;
    }

    final typeNames = <String>[];
    for (final type in types) {
      if (type is! String || type.trim().isEmpty) return null;
      typeNames.add(type);
    }
    final statValues = <String, int>{};
    for (final stat in stats) {
      if (stat is! Map) return null;
      final statName = stat['name'];
      final value = stat['value'];
      if (statName is! String ||
          !pokemonStatNames.contains(statName) ||
          statValues.containsKey(statName) ||
          value is! int ||
          value < 0) {
        return null;
      }
      statValues[statName] = value;
    }
    if (statValues.length != pokemonStatNames.length) return null;
    final abilityList = <PokemonAbility>[];
    for (final ability in abilities) {
      if (ability is! Map) return null;
      final abilityName = ability['name'];
      final isHidden = ability['isHidden'];
      if (abilityName is! String ||
          abilityName.trim().isEmpty ||
          isHidden is! bool) {
        return null;
      }
      abilityList.add(PokemonAbility(name: abilityName, isHidden: isHidden));
    }

    return PokemonDetail(
      id: detail.id,
      name: name,
      heightMetres: height.toDouble(),
      weightKilograms: weight.toDouble(),
      types: typeNames,
      stats: {for (final name in pokemonStatNames) name: statValues[name]!},
      abilities: abilityList,
      artworkUrl: artworkUrl as String?,
      animatedArtworkUrl: animated is String ? animated : null,
    );
  }
}
