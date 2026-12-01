import 'dart:async';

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
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_sprite.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';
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

    group('sprite hero', () {
      /// The sprite in flight: during a flight the card hides its own, so
      /// the only one on stage is the one the hero overlay carries.
      Finder flyingSprite() => find.byType(PokemonSprite);

      /// The opacity of the flight: Flutter fades out a flight that loses
      /// its destination.
      double flightOpacity(WidgetTester tester) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: flyingSprite(),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;

      /// The slot where the flight lands, relative to the detail page,
      /// which moves on its own during the page transition.
      Rect landingSlot(WidgetTester tester) {
        final page = find.byType(PokemonDetailView);
        return tester
            .getRect(
              find.descendant(of: page, matching: find.byType(PokemonHero)),
            )
            .shift(-tester.getTopLeft(page));
      }

      void setSize(WidgetTester tester, Size size) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }

      for (final size in const [Size(390, 844), Size(1440, 900)]) {
        final layout = size.width < 600 ? 'stacked' : 'side-by-side';
        testWidgets('flies the card sprite to the $layout artwork slot, also '
            'when the data arrives mid-flight', (tester) async {
          setSize(tester, size);
          final detail = Completer<Fetched<PokemonDetail>>();
          when(() => repository.fetchPokemon(25))
              .thenAnswer((_) => detail.future);
          await pump(tester, '/');
          final card = tester.getRect(flyingSprite());

          await tester.tap(find.byType(PokemonCard));
          await tester.pump();
          await tester.pump(AppMotion.heroTransition ~/ 4);
          // Still loading: the sprite heads for the skeleton's slot.
          expect(find.byType(PokemonDetailLoadingContent), findsOneWidget);
          final slot = landingSlot(tester);
          expect(slot.size, const Size.square(276));
          final early = tester.getRect(flyingSprite());
          expect(early, isNot(card));

          detail.complete(Fetched(pokemonDetailFixture()));
          // Frame by frame: a flight that loses its destination starts
          // fading on the tick after the one that notices.
          for (var i = 0; i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          // Loaded mid-flight: the data is on screen at once, the slot has
          // not moved, and the flight goes on without fading.
          expect(
            find.descendant(
              of: find.byType(PokemonDetailView),
              matching: find.text('Pikachu'),
            ),
            findsOneWidget,
          );
          expect(landingSlot(tester), rectMoreOrLessEquals(slot));
          expect(flyingSprite(), findsOneWidget);
          expect(flightOpacity(tester), 1);

          await tester.pump(AppMotion.heroTransition ~/ 2);
          expect(flyingSprite(), findsNothing);
          expect(landingSlot(tester), rectMoreOrLessEquals(slot));
        });

        testWidgets('flies the sprite back to its card from the $layout '
            'detail', (tester) async {
          setSize(tester, size);
          await pump(tester, '/');
          final card = tester.getRect(flyingSprite());
          await tester.tap(find.byType(PokemonCard));
          await tester.pumpAndSettle();
          expect(flyingSprite(), findsNothing);

          await tester.tap(find.byTooltip('Back to Pokédex'));
          await tester.pump();
          await tester.pump(AppMotion.heroTransition ~/ 2);
          expect(tester.getRect(flyingSprite()), isNot(card));
          expect(flightOpacity(tester), 1);

          await tester.pumpAndSettle();
          expect(tester.getRect(flyingSprite()), card);
        });
      }

      testWidgets('takes the hero time and lands when the page settles', (
        tester,
      ) async {
        await pump(tester, '/');
        await tester.tap(find.byType(PokemonCard));
        await tester.pump();
        await tester.pump(
          AppMotion.heroTransition - const Duration(milliseconds: 20),
        );
        expect(flyingSprite(), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 40));
        expect(flyingSprite(), findsNothing);
      });

      testWidgets('does not fly with reduce motion', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await pump(tester, '/');
        final card = tester.getRect(flyingSprite());
        await tester.tap(find.byType(PokemonCard));
        await tester.pump();
        // Flutter already shortens every route animation to 5 % with reduce
        // motion (21 ms here): look at the first frame of the transition,
        // when a flight would be on its way.
        await tester.pump(const Duration(milliseconds: 8));
        // The detail is already there and the sprite never left its card.
        expect(
          find.descendant(
            of: find.byType(PokemonDetailView),
            matching: find.text('Pikachu'),
          ),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.byType(PokemonSprite, skipOffstage: false)),
          card,
        );
        expect(
          find.descendant(
            of: find.byType(Overlay),
            matching: find.byWidgetPredicate(
              (widget) => widget is HeroMode && widget.enabled,
            ),
          ),
          findsNothing,
        );
        await tester.pumpAndSettle();
      });

      testWidgets('does not fly when the detail is opened from its URL', (
        tester,
      ) async {
        router = createAppRouter(initialLocation: '/pokemon/25');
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
        await tester.pump();
        await tester.pump(AppMotion.heroTransition ~/ 2);
        expect(flyingSprite(), findsNothing);
        expect(find.text('Pikachu'), findsOneWidget);
      });

      testWidgets('keeps the list items and scroll across the flights', (
        tester,
      ) async {
        when(() => repository.fetchPage(offset: 0)).thenAnswer(
          (_) async => Fetched(
            PokemonPage(
              items: List.generate(
                40,
                (index) => PokemonListItem(
                  id: index + 1,
                  name: 'pokemon-${index + 1}',
                ),
              ),
              hasMore: false,
            ),
          ),
        );
        await pump(tester, '/');
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, -1000),
        );
        await tester.pumpAndSettle();
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        final position = scrollable.position.pixels;
        final items = tester
            .element(find.byType(PokedexPage))
            .read<PokedexCubit>()
            .state
            .items;
        final card = find.byType(PokemonCard).hitTestable().first;
        final cardSprite = tester.getRect(
          find.descendant(of: card, matching: find.byType(PokemonSprite)),
        );

        await tester.tap(card);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Back to Pokédex'));
        await tester.pump();
        await tester.pump(AppMotion.heroTransition ~/ 2);
        // Mid-flight back, the list under it is already at its offset.
        expect(scrollable.position.pixels, position);
        await tester.pumpAndSettle();

        expect(scrollable.position.pixels, position);
        expect(
          tester
              .element(find.byType(PokedexPage))
              .read<PokedexCubit>()
              .state
              .items,
          same(items),
        );
        expect(
          tester.getRect(
            find.descendant(
              of: find.byType(PokemonCard).hitTestable().first,
              matching: find.byType(PokemonSprite),
            ),
          ),
          cardSprite,
        );
      });
    });
  });
}
