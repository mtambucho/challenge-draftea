import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

class PokemonDetailPage extends StatelessWidget {
  const new({required this.id, super.key});
  final int id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final cubit = PokemonDetailCubit(
        repository: context.read<PokemonRepository>(),
        classifier: context.read<FailureClassifier>(),
        id: id,
      );
      unawaited(cubit.load());
      return cubit;
    },
    child: const PokemonDetailView(),
  );
}
