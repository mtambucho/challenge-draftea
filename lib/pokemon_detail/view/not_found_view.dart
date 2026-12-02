import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/navigation/app_routes.dart';

class NotFoundView extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: StateView(
              icon: Icons.search_rounded,
              color: context.palette.info,
              title: context.l10n.notFoundTitle,
              message: context.l10n.notFoundMessage,
              action: (
                label: context.l10n.backToPokedex,
                icon: Icons.arrow_back_rounded,
                onPressed: () => context.goNamed(AppRoutes.pokedex),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
