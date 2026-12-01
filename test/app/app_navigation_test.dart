import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/app_router.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../helpers/pokemon_detail_fixture.dart';

class _MockRepository extends Mock implements PokemonRepository;

class _MockNetworkStatus extends Mock implements NetworkStatus;

void main() {
  group('Navigation', () {
    late PokemonRepository repository;
    late GoRouter router;
    setUp(() {
      repository = _MockRepository();
      when(() => repository.fetchPage(offset: any(named: 'offset'))).thenAnswer(
        (_) async => const Fetched(
          PokemonPage(
            items: [PokemonListItem(id: 25, name: 'pikachu')],
            hasMore: false,
          ),
        ),
      );
      when(() => repository.fetchPokemon(any()))
          .thenAnswer((_) async => Fetched(pokemonDetailFixture()));
    });
    Future<void> pump(WidgetTester tester, String location) async {
      router = createAppRouter(initialLocation: location);
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider.value(value: repository),
            RepositoryProvider.value(
              value: FailureClassifier(networkStatus: _MockNetworkStatus()),
            ),
          ],
          child: App(router: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('direct /pokemon/25 opens detail and app back goes to list', (
      tester,
    ) async {
      await pump(tester, '/pokemon/25');
      expect(find.byType(PokemonDetailPage), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      verify(() => repository.fetchPokemon(25)).called(1);
      await tester.tap(find.byTooltip('Back to Pokédex'));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.byType(PokedexPage), findsOneWidget);
    });
    for (final path in [
      '/pokemon/abc',
      '/pokemon/0',
      '/unknown',
      '/pokemon/-1',
      '/pokemon/1.2',
    ]) {
      testWidgets('$path shows not found without requesting detail', (
        tester,
      ) async {
        await pump(tester, path);
        expect(find.text('Pokémon not found'), findsOneWidget);
        expect(find.text('Retry'), findsNothing);
        verifyNever(() => repository.fetchPokemon(any()));
        await tester.tap(find.text('Back to Pokédex'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/');
        expect(find.byType(PokedexPage), findsOneWidget);
      });
    }
    testWidgets('404 offers a working list link and no Retry', (tester) async {
      when(() => repository.fetchPokemon(99999))
          .thenThrow(const PokemonNotFoundException());
      await pump(tester, '/pokemon/99999');
      expect(find.text('Pokémon not found'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      await tester.tap(find.text('Back to Pokédex'));
      await tester.pumpAndSettle();
      expect(find.byType(PokedexPage), findsOneWidget);
    });
    testWidgets('opens a detail and goes back with the keyboard only', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, '/');

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/pokemon/25');

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('retains list scroll position when returning from detail', (
      tester,
    ) async {
      when(() => repository.fetchPage(offset: 0)).thenAnswer(
        (_) async => Fetched(
          PokemonPage(
            items: List.generate(
              40,
              (index) =>
                  PokemonListItem(id: index + 1, name: 'pokemon-${index + 1}'),
            ),
            hasMore: false,
          ),
        ),
      );
      await pump(tester, '/');
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -1000));
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final position = scrollable.position.pixels;
      expect(position, greaterThan(0));
      await tester.tap(find.byType(PokemonCard).hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back to Pokédex'));
      await tester.pumpAndSettle();
      expect(
        tester.state<ScrollableState>(find.byType(Scrollable).first),
        same(scrollable),
      );
      expect(scrollable.position.pixels, position);
    });

    testWidgets('changing the detail id loads a new Cubit for that id', (
      tester,
    ) async {
      await pump(tester, '/pokemon/25');
      final before = tester
          .element(find.byType(PokemonDetailView))
          .read<PokemonDetailCubit>();
      router.goNamed(AppRoutes.pokemonDetail, pathParameters: {'id': '6'});
      await tester.pumpAndSettle();
      final after = tester
          .element(find.byType(PokemonDetailView))
          .read<PokemonDetailCubit>();
      expect(after, isNot(same(before)));
      expect(after.id, 6);
      expect(before.isClosed, isTrue);
      verify(() => repository.fetchPokemon(25)).called(1);
      verify(() => repository.fetchPokemon(6)).called(1);
    });

    testWidgets(
      'card navigates by id and preserves list Cubit, items and page',
      (tester) async {
        await pump(tester, '/');
        final beforePage = tester.element(find.byType(PokedexPage));
        final before = beforePage.read<PokedexCubit>();
        final items = before.state.items;
        await tester.tap(find.byType(PokemonCard));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/pokemon/25');
        expect(find.byType(PokemonDetailPage), findsOneWidget);
        expect(
          tester.element(find.byType(PokedexPage, skipOffstage: false)),
          same(beforePage),
        );
        expect(
          tester.element(find.byType(PokemonDetailPage)).read<PokedexCubit>(),
          same(before),
        );
        await tester.tap(find.byTooltip('Back to Pokédex'));
        await tester.pumpAndSettle();
        final after = tester
            .element(find.byType(PokedexPage))
            .read<PokedexCubit>();
        expect(after, same(before));
        expect(after.state.items, same(items));
        expect(find.text('Pikachu'), findsOneWidget);
        verify(() => repository.fetchPage(offset: 0)).called(1);
      },
    );
  });
}
