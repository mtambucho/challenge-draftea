import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The app. Expects a [PokemonRepository], a [NetworkStatus], a
/// [FailureClassifier] and a `PokemonImages` above it (see `main`).
///
/// The [PokedexCubit] is created here, once and above [MaterialApp], so the
/// list keeps its items across navigation (spec, F2). The list page consumes
/// this instance. The [NetworkCubit] is created here too, once for the
/// whole app.
class App extends StatefulWidget {
  const new({this.router, super.key});

  final GoRouter? router;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router = widget.router ?? createAppRouter();

  @override
  void dispose() {
    if (widget.router == null) _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) {
            final cubit = PokedexCubit(
              repository: context.read<PokemonRepository>(),
              classifier: context.read<FailureClassifier>(),
            );
            unawaited(cubit.load());
            return cubit;
          },
        ),
        BlocProvider(
          create: (context) {
            final cubit = NetworkCubit(
              networkStatus: context.read<NetworkStatus>(),
            );
            unawaited(cubit.watch());
            return cubit;
          },
        ),
      ],
      child: MaterialApp.router(
        routerConfig: _router,
        onGenerateTitle: (context) => context.l10n.appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // One shimmer for every skeleton of the app (spec, F7 A2).
        builder: (context, child) => SkeletonShimmer(child: child!),
      ),
    );
  }
}
