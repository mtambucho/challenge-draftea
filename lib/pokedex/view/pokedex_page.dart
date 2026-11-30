import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';

/// Entry point of the list screen.
///
/// Unlike other pages, it does not provide its Cubit: the `PokedexCubit` is
/// created once above the app (see `App`) so the list keeps its items while
/// the user navigates (spec, F2). This page consumes that instance.
class PokedexPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => const PokedexView();
}
