import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../helpers/test_pokemon_images.dart';

class _MockPokemonRepository extends Mock implements PokemonRepository;

class _MockNetworkStatus extends Mock implements NetworkStatus;

void main() {
  group(App, () {
    late PokemonRepository repository;
    late NetworkStatus networkStatus;

    setUp(() {
      repository = _MockPokemonRepository();
      networkStatus = _MockNetworkStatus();
      when(() => networkStatus.isOffline()).thenAnswer((_) async => false);
      when(() => networkStatus.watchOffline())
          .thenAnswer((_) => const Stream.empty());
      when(
        () => repository.watchPage(
          offset: any(named: 'offset'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const Fetched(
            PokemonPage(
              items: [PokemonListItem(id: 25, name: 'pikachu')],
              hasMore: false,
            ),
          ),
        ),
      );
    });

    Future<void> pumpApp(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider.value(value: repository),
            RepositoryProvider<NetworkStatus>.value(value: networkStatus),
            RepositoryProvider<PokemonImages>.value(value: TestPokemonImages()),
            RepositoryProvider.value(
              value: FailureClassifier(networkStatus: networkStatus),
            ),
          ],
          child: const App(),
        ),
      );
      await tester.pump();
    }

    testWidgets('opens on the list and loads its first page', (tester) async {
      await pumpApp(tester);

      expect(find.byType(PokedexPage), findsOneWidget);
      expect(find.text('Pokédex'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      verify(() => repository.watchPage(offset: 0)).called(1);
    });

    testWidgets('provides one list Cubit above the MaterialApp', (
      tester,
    ) async {
      await pumpApp(tester);

      final aboveApp = tester.element(find.byType(MaterialApp));
      final inPage = tester.element(find.byType(PokedexPage));

      expect(inPage.read<PokedexCubit>(), same(aboveApp.read<PokedexCubit>()));
    });

    testWidgets('exposes the palette through the theme', (tester) async {
      await pumpApp(tester);

      final context = tester.element(find.byType(Scaffold));

      expect(context.palette, same(AppPalette.dark));
      expect(Theme.of(context).colorScheme.primary, AppPalette.dark.accent);
    });
  });
}
