import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

import 'test_pokemon_images.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside the app theme, localizations and skeleton
  /// shimmer, as `App` does, with the [NetworkCubit] that `App` provides:
  /// [network], or one that reports a network and never changes. The
  /// images are [images], or a [TestPokemonImages] that draws a local SVG.
  ///
  /// The shimmer repeats while a skeleton is on screen, so a loading state
  /// never settles: advance it with `pump(duration)`, not `pumpAndSettle`.
  Future<void> pumpApp(
    Widget widget, {
    NetworkCubit? network,
    PokemonImages? images,
  }) {
    return pumpWidget(
      RepositoryProvider<PokemonImages>.value(
        value: images ?? TestPokemonImages(),
        child: BlocProvider.value(
          value: network ?? _NetworkAvailable(),
          child: MaterialApp(
            theme: AppTheme.dark,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => SkeletonShimmer(child: child!),
            home: widget,
          ),
        ),
      ),
    );
  }
}

/// A network that is there from the start and never changes.
class _NetworkAvailable extends Cubit<DeviceNetwork> implements NetworkCubit {
  new() : super(DeviceNetwork.available);

  @override
  Future<void> watch() async {}
}
