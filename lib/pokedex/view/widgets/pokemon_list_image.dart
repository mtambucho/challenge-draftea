import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

/// The image of a list card: the SVG illustration, or the official artwork
/// when the SVG does not load (it does not exist for about a quarter of the
/// ids). Without either, a placeholder. Decorative: the card already names
/// the Pokémon.
///
/// The image is downloaded when the card is built, that is, when it enters
/// the screen (the grid is lazy).
///
/// The SVG is drawn once into a bitmap at its size and reused on every
/// frame: a "dream world" SVG has 50 to 240 paths, and drawing them on every
/// scroll frame for every visible card made the list stutter (D43). On Web
/// the browser draws it, off the Dart code, since `flutter_svg` would parse
/// it on the UI thread there.
class PokemonListImage extends StatelessWidget {
  const new({required this.url, required this.fallbackUrl, super.key});

  /// The SVG illustration.
  final String url;

  /// The bitmap shown when [url] fails.
  final String fallbackUrl;

  /// Side of the square the image is drawn in.
  static const double size = 120;
  static const double _placeholderIconSize = 40;

  @override
  Widget build(BuildContext context) {
    if (browserSvgImageFor case final browserSvg?) {
      final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
      return ExcludeSemantics(
        child: Image(
          image: browserSvg(url, pixels),
          width: size,
          height: size,
          fit: BoxFit.contain,
          alignment: Alignment.bottomCenter,
          errorBuilder: (context, error, stackTrace) => _Fallback(fallbackUrl),
        ),
      );
    }
    return ExcludeSemantics(
      child: SvgPicture(
        svgLoaderFor(url),
        width: size,
        height: size,
        // Rests on the labels: a wide Pokémon leaves the number above it free.
        alignment: Alignment.bottomCenter,
        renderingStrategy: RenderingStrategy.raster,
        placeholderBuilder: (context) => const SizedBox.square(dimension: size),
        errorBuilder: (context, error, stackTrace) => _Fallback(fallbackUrl),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  const new(this.url);

  final String url;

  @override
  Widget build(BuildContext context) {
    // On Web the browser decodes the image; resizing does not apply there.
    final decodeSize = kIsWeb
        ? null
        : (PokemonListImage.size * MediaQuery.devicePixelRatioOf(context))
              .round();
    return CachedNetworkImage(
      imageUrl: url,
      cacheManager: pokemonImageCacheManager,
      width: PokemonListImage.size,
      height: PokemonListImage.size,
      memCacheWidth: decodeSize,
      memCacheHeight: decodeSize,
      alignment: Alignment.bottomCenter,
      // No fade: animations are optional polish (spec, section 5).
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) => const SizedBox.shrink(),
      errorWidget: (context, url, error) => Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          size: PokemonListImage._placeholderIconSize,
          color: context.palette.textTertiary,
        ),
      ),
    );
  }
}
