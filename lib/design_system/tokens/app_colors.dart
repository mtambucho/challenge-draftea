import 'package:material_ui/material_ui.dart';

/// Raw colour values from `design/tokens.json`.
///
/// Widgets never read these directly: they go through the theme
/// (`context.palette` or `Theme.of(context).colorScheme`).
abstract final class AppColors {
  static const bg = Color(0xFF0B0B12);
  static const surface1 = Color(0xFF14141F);
  static const surface2 = Color(0xFF1C1C2A);
  static const surface3 = Color(0xFF272739);
  static const text = Color(0xFFF4F3FF);
  static const text2 = Color(0xFFABAAC8);
  static const text3 = Color(0xFF8E8DAB);
  static const accent = Color(0xFFC6F432);
  static const onAccent = Color(0xFF0B0B12);
  static const warningBg = Color(0xFF2A2216);
  static const warning = Color(0xFFFFB23E);
  static const error = Color(0xFFFF6B57);
  static const info = Color(0xFF45B5FF);
  static const focusRing = Color(0xFFC6F432);

  /// Default card stroke: white at 6 % (`design/source/V2_Card.dc.html`).
  static const cardStroke = Color(0x0FFFFFFF);
  static const white = Color(0xFFFFFFFF);

  /// Tints for list cards: `listTints[(number - 1) % listTints.length]`.
  static const listTints = <Color>[
    Color(0xFFFF6B57), // coral
    Color(0xFFFFB23E), // amber
    Color(0xFF34E0A1), // mint
    Color(0xFF45B5FF), // sky
    Color(0xFFA585FF), // violet
    Color(0xFFFF6FC8), // pink
  ];

  /// Background colour of each Pokémon type, keyed by the API type name.
  static const types = <String, Color>{
    'normal': Color(0xFFB9B49E),
    'fire': Color(0xFFFF7B35),
    'water': Color(0xFF3E8EFF),
    'electric': Color(0xFFFFD420),
    'grass': Color(0xFF3FD15E),
    'ice': Color(0xFF62E0E8),
    'fighting': Color(0xFFF0444F),
    'poison': Color(0xFFBD55EA),
    'ground': Color(0xFFE4A94D),
    'flying': Color(0xFF93ABFF),
    'psychic': Color(0xFFFF5596),
    'bug': Color(0xFFA8D92C),
    'rock': Color(0xFFCDB25E),
    'ghost': Color(0xFF8B6CF0),
    'dragon': Color(0xFF7458FF),
    'dark': Color(0xFFA08474),
    'steel': Color(0xFFA7BBCF),
    'fairy': Color(0xFFFF8FDB),
  };

  /// Types whose label needs light text to keep an AA contrast ratio.
  static const typesWithLightText = <String>{'dragon'};
}
