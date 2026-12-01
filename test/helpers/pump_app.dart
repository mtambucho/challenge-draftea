import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/l10n/l10n.dart';

import 'test_pokemon_images.dart';

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside the app theme, localizations and skeleton
  /// shimmer, as `App` does. The images are [images], or a
  /// [TestPokemonImages] that draws a local bitmap.
  ///
  /// The shimmer repeats while a skeleton is on screen, so a loading state
  /// never settles: advance it with `pump(duration)`, not `pumpAndSettle`.
  Future<void> pumpApp(Widget widget, {PokemonImages? images}) {
    return pumpWidget(
      RepositoryProvider<PokemonImages>.value(
        value: images ?? TestPokemonImages(),
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => SkeletonShimmer(child: child!),
          home: widget,
        ),
      ),
    );
  }
}
