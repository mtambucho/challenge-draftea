import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

class TypePill extends StatelessWidget {
  const new({required this.type, super.key});
  final String type;

  @override
  Widget build(BuildContext context) {
    final colors = context.palette.typeColorsOf(type);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.typePill),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        DisplayFormat.name(type),
        style: Theme.of(context).textTheme.labelLarge
            ?.copyWith(color: colors.foreground),
      ),
    );
  }
}
