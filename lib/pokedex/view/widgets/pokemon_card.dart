import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_sprite.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// A list card: watermark number, sprite, `#025` and the name, over a
/// gradient of the card tint.
class PokemonCard extends StatelessWidget {
  const new({required this.pokemon, required this.onTap, super.key});

  final PokemonListItem pokemon;
  final VoidCallback onTap;

  /// Proportion of the phone card in the design (173 × 212).
  static const double aspectRatio = 173 / 212;

  /// Minimum height of every card, never a fixed one: a long name or scaled
  /// text makes the card grow (`V2_Card4Col`).
  static const double minHeight = 212;

  // Tint opacity of the gradient per state (`tokens.json`, listTintPalette;
  // focus from `V2_Card`).
  static const double _tintAlpha = 0.26;
  static const double _tintAlphaHovered = 0.40;
  static const double _tintAlphaFocused = 0.30;
  static const double _tintAlphaPressed = 0.18;
  static const double _strokeAlphaHovered = 0.55;
  static const double _watermarkAlpha = 0.20;

  /// Where the gradient reaches the surface colour.
  static const double _surfaceStop = 0.64;

  /// Watermark size relative to the card width.
  static const double _watermarkScale = 0.52;
  static const Offset _watermarkOffset = Offset(10, -6);

  /// Height of the area that shows the sprite, from the top of the card.
  /// The sprite is clipped to it, so it never paints over the labels.
  static const double spriteAreaHeight = 150;

  /// The 2× sprite (192 dp) is taller than the creature it holds: drawing it
  /// from this offset centres the creature in [spriteAreaHeight]. The
  /// clipped band keeps rows 10 to 85 of the 96 px source, where nearly
  /// every sprite fits.
  static const double _spriteTop = -20;

  /// Space left under the labels (`V2_Card4Col`).
  static const double _labelBottom = 14;

  // A 160° CSS gradient, as in the design.
  static const _gradientBegin = Alignment(-0.36, -1);
  static const _gradientEnd = Alignment(0.36, 1);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final tint = palette.listTint(pokemon.id);
    final name = DisplayFormat.name(pokemon.name);

    return PressableCard(
      onTap: onTap,
      semanticLabel: context.l10n.pokemonCardLabel(name, pokemon.id),
      builder: (context, states) {
        final hovered = states.contains(WidgetState.hovered);
        final tintAlpha = states.contains(WidgetState.pressed)
            ? _tintAlphaPressed
            : hovered
            ? _tintAlphaHovered
            : states.contains(WidgetState.focused)
            ? _tintAlphaFocused
            : _tintAlpha;
        final borderRadius = BorderRadius.circular(AppRadius.card);

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: _gradientBegin,
              end: _gradientEnd,
              colors: [
                tint.withValues(alpha: tintAlpha),
                palette.surface1,
              ],
              stops: const [0, _surfaceStop],
            ),
            border: Border.all(
              color: hovered
                  ? tint.withValues(alpha: _strokeAlphaHovered)
                  : palette.cardStroke,
            ),
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minHeight),
              // Passthrough: in a grid row the card takes the row height and
              // the labels sit at its bottom; alone it is as tall as needed.
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  // Positioned, so it never adds to the height of the card.
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Align(
                        alignment: Alignment.topLeft,
                        child: Transform.translate(
                          offset: _watermarkOffset,
                          child: Text(
                            DisplayFormat.paddedNumber(pokemon.id),
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.visible,
                            textScaler: TextScaler.noScaling,
                            style:
                                AppTextStyle.watermark(
                                  constraints.maxWidth * _watermarkScale,
                                ).copyWith(
                                  color: tint.withValues(
                                    alpha: _watermarkAlpha,
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Sprite on top and labels at the bottom, in a Column: the
                  // labels can only push the card taller, never slide under
                  // the sprite.
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        key: const Key('pokemonCard_spriteArea'),
                        height: spriteAreaHeight,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topCenter,
                            minWidth: PokemonSprite.size,
                            maxWidth: PokemonSprite.size,
                            minHeight: PokemonSprite.size,
                            maxHeight: PokemonSprite.size,
                            child: Transform.translate(
                              offset: const Offset(0, _spriteTop),
                              child: PokemonHero(
                                id: pokemon.id,
                                child: PokemonSprite(url: pokemon.spriteUrl),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        key: const Key('pokemonCard_labels'),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          _labelBottom,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DisplayFormat.pokedexNumber(pokemon.id),
                              style: textTheme.labelSmall?.copyWith(
                                color: tint,
                              ),
                            ),
                            Text(name, style: textTheme.titleSmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
