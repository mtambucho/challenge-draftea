/// How numbers and API names are shown on screen.
abstract final class DisplayFormat {
  /// The Pokédex number with at least three digits: `25` → `025`.
  static String paddedNumber(int number) => number.toString().padLeft(3, '0');

  /// The Pokédex number as a label: `25` → `#025`.
  static String pokedexNumber(int number) => '#${paddedNumber(number)}';

  /// An API name with its first letter in upper case: `mr-mime` → `Mr-mime`.
  static String name(String apiName) {
    if (apiName.isEmpty) return apiName;
    return apiName[0].toUpperCase() + apiName.substring(1);
  }
}
