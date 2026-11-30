/// How numbers and API names are shown on screen.
abstract final class DisplayFormat {
  /// The Pokédex number with at least three digits: `25` → `025`.
  static String paddedNumber(int number) => number.toString().padLeft(3, '0');

  /// The Pokédex number as a label: `25` → `#025`.
  static String pokedexNumber(int number) => '#${paddedNumber(number)}';

  /// An API name with each hyphen-separated part capitalised:
  /// `mr-mime` → `Mr-Mime`, `pikachu` → `Pikachu`.
  static String name(String apiName) {
    return apiName
        .split('-')
        .map(
          (part) =>
              part.isEmpty ? part : part[0].toUpperCase() + part.substring(1),
        )
        .join('-');
  }
}
