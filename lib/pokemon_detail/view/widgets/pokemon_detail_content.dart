import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

class PokemonDetailContent extends StatelessWidget {
  const new({required this.pokemon, super.key});
  final PokemonDetail pokemon;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context).textTheme;
    final palette = context.palette;
    final color = palette.typeColorsOf(pokemon.types.first).background;
    final labels = <String, String>{
      'hp': l10n.statHp,
      'attack': l10n.statAttack,
      'defense': l10n.statDefense,
      'special-attack': l10n.statSpecialAttack,
      'special-defense': l10n.statSpecialDefense,
      'speed': l10n.statSpeed,
    };
    final measurements = [
      _Measurement(
        label: l10n.heightLabel,
        value: l10n.heightValue(pokemon.heightMetres.toStringAsFixed(1)),
      ),
      _Measurement(
        label: l10n.weightLabel,
        value: l10n.weightValue(pokemon.weightKilograms.toStringAsFixed(1)),
      ),
    ];
    return ColoredBox(
      color: palette.surface1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.huge,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DisplayFormat.pokedexNumber(pokemon.id),
              style: theme.labelLarge?.copyWith(color: color),
            ),
            Semantics(
              header: true,
              child: Text(
                DisplayFormat.name(pokemon.name),
                style: theme.displaySmall,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final type in pokemon.types) TypePill(type: type),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            if (MediaQuery.textScalerOf(context).scale(1) >
                AppBreakpoints.largeTextScale)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  measurements.first,
                  const SizedBox(height: AppSpacing.md),
                  measurements.last,
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: measurements.first),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: measurements.last),
                ],
              ),
            const SizedBox(height: AppSpacing.xxxl),
            Wrap(
              spacing: AppSpacing.xxl,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.baseStatsTitle, style: theme.titleLarge),
                Text(
                  l10n.totalStats(pokemon.totalStats),
                  style: theme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final (order, stat) in pokemon.stats.entries.indexed)
              StatBar(
                label: labels[stat.key]!,
                value: stat.value,
                color: color,
                order: order,
              ),
            // Some forms come without abilities: no empty section for them.
            if (pokemon.abilities.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xxxl),
              Text(l10n.abilitiesTitle, style: theme.titleLarge),
              const SizedBox(height: AppSpacing.md),
            ],
            for (final ability in pokemon.abilities) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: palette.surface2,
                  borderRadius: BorderRadius.circular(AppRadius.row),
                ),
                child: Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      DisplayFormat.name(ability.name),
                      style: theme.labelLarge,
                    ),
                    if (ability.isHidden)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: palette.textTertiary),
                        ),
                        child: Text(
                          l10n.hiddenAbility,
                          style: theme.labelMedium?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}

class _Measurement extends StatelessWidget {
  const new({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.lg,
    ),
    decoration: BoxDecoration(
      color: context.palette.surface2,
      borderRadius: BorderRadius.circular(AppRadius.card),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: context.palette.textTertiary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(value, style: Theme.of(context).textTheme.headlineLarge),
      ],
    ),
  );
}
