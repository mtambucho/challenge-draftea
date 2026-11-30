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

  /// Height of the phone card. Narrower cards (four columns at 600 dp) keep
  /// it, so the 2× sprite does not run into the labels.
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

  /// The 2× sprite box is taller than the creature it holds: this offset
  /// centres the creature in the space above the labels.
  static const double _spriteTop = -16;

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return Stack(
                  children: [
                    Positioned(
                      left: _watermarkOffset.dx,
                      top: _watermarkOffset.dy,
                      child: Text(
                        DisplayFormat.paddedNumber(pokemon.id),
                        maxLines: 1,
                        softWrap: false,
                        textScaler: TextScaler.noScaling,
                        style: AppTextStyle.watermark(width * _watermarkScale)
                            .copyWith(
                              color: tint.withValues(alpha: _watermarkAlpha),
                            ),
                      ),
                    ),
                    Positioned(
                      top: _spriteTop,
                      left: (width - PokemonSprite.size) / 2,
                      width: PokemonSprite.size,
                      height: PokemonSprite.size,
                      child: PokemonSprite(url: pokemon.spriteUrl),
                    ),
                    Positioned(
                      left: AppSpacing.lg,
                      right: AppSpacing.lg,
                      bottom: AppSpacing.md,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DisplayFormat.pokedexNumber(pokemon.id),
                            style: textTheme.labelSmall?.copyWith(color: tint),
                          ),
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}
