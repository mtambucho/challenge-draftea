import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/design_system/design_system.dart';

/// The 96 px pixel-art sprite of a Pokémon, drawn at 2× with no filtering so
/// its pixels stay sharp. Decorative: the card already names the Pokémon.
///
/// The image is downloaded when the card is built, that is, when it enters
/// the screen (the grid is lazy). Without an image it shows a placeholder.
class PokemonSprite extends StatelessWidget {
  const new({required this.url, super.key});

  final String url;

  static const double size = AppSizes.spriteSource * AppSizes.spriteScale;
  static const double _placeholderIconSize = 40;

  @override
  Widget build(BuildContext context) {
    final placeholder = Icon(
      Icons.image_not_supported_outlined,
      size: _placeholderIconSize,
      color: context.palette.textTertiary,
    );
    return ExcludeSemantics(
      child: CachedNetworkImage(
        imageUrl: url,
        cacheManager: pokemonImageCacheManager,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
        // No fade: animations are optional polish (spec, section 5).
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (context, url) => const SizedBox.shrink(),
        errorWidget: (context, url, error) => Center(child: placeholder),
      ),
    );
  }
}
