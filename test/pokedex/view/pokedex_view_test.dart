import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card_skeleton.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../../helpers/helpers.dart';

class _MockPokedexCubit extends MockCubit<PokedexState> implements PokedexCubit;

List<PokemonListItem> _items(int count) => [
  for (var id = 1; id <= count; id++)
    PokemonListItem(id: id, name: 'pokemon-$id'),
];

PokedexState _loaded(List<PokemonListItem> items) =>
    PokedexState(status: PokedexStatus.success, items: items, nextOffset: 40);

void main() {
  group(PokedexView, () {
    late PokedexCubit cubit;

    setUp(() {
      cubit = _MockPokedexCubit();
      when(() => cubit.loadMore()).thenAnswer((_) async {});
      when(() => cubit.retry()).thenAnswer((_) async {});
      when(() => cubit.refresh()).thenAnswer((_) async {});
    });

    Future<void> pumpView(
      WidgetTester tester,
      PokedexState state, {
      bool showRefreshButton = false,
    }) {
      when(() => cubit.state).thenReturn(state);
      return tester.pumpApp(
        BlocProvider.value(
          value: cubit,
          child: PokedexView(showRefreshButton: showRefreshButton),
        ),
      );
    }

    testWidgets('shows skeletons and no cards while loading', (tester) async {
      await pumpView(tester, const PokedexState(status: PokedexStatus.loading));

      expect(find.byType(PokemonCardSkeleton), findsWidgets);
      expect(find.byType(PokemonCard), findsNothing);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('shows the no-response error with Retry', (tester) async {
      await pumpView(
        tester,
        const PokedexState(
          status: PokedexStatus.failure,
          failure: PokedexFailure.noResponse,
        ),
      );

      expect(find.text("Can't reach the server"), findsOneWidget);
      expect(find.text('Check your connection and try again.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Our Pokédex took a tumble'), findsNothing);
      expect(find.textContaining('Offline'), findsNothing);
    });

    testWidgets('shows the server error with Retry', (tester) async {
      await pumpView(
        tester,
        const PokedexState(
          status: PokedexStatus.failure,
          failure: PokedexFailure.badResponse,
        ),
      );

      expect(find.text('Our Pokédex took a tumble'), findsOneWidget);
      expect(find.text("Can't reach the server"), findsNothing);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('Retry on the error state calls retry', (tester) async {
      await pumpView(
        tester,
        const PokedexState(
          status: PokedexStatus.failure,
          failure: PokedexFailure.noResponse,
        ),
      );

      await tester.tap(find.text('Retry'));

      verify(() => cubit.retry()).called(1);
    });

    testWidgets('shows the empty state without Retry', (tester) async {
      await pumpView(tester, _loaded(const []));

      expect(find.text('No Pokémon found'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      expect(find.byType(PokemonCard), findsNothing);
    });

    testWidgets('shows number and capitalised name on each card', (
      tester,
    ) async {
      await pumpView(
        tester,
        _loaded(const [
          PokemonListItem(id: 25, name: 'pikachu'),
          PokemonListItem(id: 10001, name: 'deoxys-attack'),
        ]),
      );

      expect(find.byType(PokemonCard), findsNWidgets(2));
      expect(find.text('#025'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('#10001'), findsOneWidget);
      expect(find.text('Deoxys-Attack'), findsOneWidget);
    });

    testWidgets('announces each card with its name and number', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpView(
        tester,
        _loaded(const [PokemonListItem(id: 25, name: 'pikachu')]),
      );

      expect(find.bySemanticsLabel('Pikachu, number 25'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('keeps the items and shows Retry when the next page fails', (
      tester,
    ) async {
      await pumpView(
        tester,
        _loaded(_items(2)).copyWith(
          nextPageStatus: PokedexNextPageStatus.failure,
          nextPageFailure: () => PokedexFailure.badResponse,
        ),
      );

      expect(find.byType(PokemonCard), findsNWidgets(2));
      expect(find.text("Couldn't load more"), findsOneWidget);

      await tester.tap(find.text('Retry'));

      verify(() => cubit.retry()).called(1);
    });

    testWidgets('shows progress at the bottom while the next page loads', (
      tester,
    ) async {
      await pumpView(
        tester,
        _loaded(_items(2))
            .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
      );

      expect(find.byType(PokemonCard), findsNWidgets(2));
      expect(find.text('Loading more…'), findsOneWidget);
    });

    testWidgets('asks for the next page near the end of the list', (
      tester,
    ) async {
      await pumpView(tester, _loaded(_items(40)));
      clearInteractions(cubit);

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -6000),
        3000,
      );
      await tester.pumpAndSettle();

      verify(() => cubit.loadMore()).called(greaterThan(0));
    });

    testWidgets('does not ask for the next page at the top of a long list', (
      tester,
    ) async {
      await pumpView(tester, _loaded(_items(40)));
      await tester.pumpAndSettle();

      verifyNever(() => cubit.loadMore());
    });

    testWidgets('shows a notice and keeps the list when a refresh fails', (
      tester,
    ) async {
      final items = _items(2);
      whenListen(
        cubit,
        Stream.fromIterable([
          _loaded(items)
              .copyWith(refreshFailure: () => PokedexFailure.noResponse),
        ]),
        initialState: _loaded(items).copyWith(isRefreshing: true),
      );
      await tester.pumpApp(
        BlocProvider.value(value: cubit, child: const PokedexView()),
      );
      await tester.pump();

      expect(
        find.text("Couldn't refresh: can't reach the server."),
        findsOneWidget,
      );
      expect(find.byType(PokemonCard), findsNWidgets(2));
    });

    testWidgets('shows the offline state with Retry', (tester) async {
      await pumpView(
        tester,
        const PokedexState(
          status: PokedexStatus.failure,
          failure: PokedexFailure.offline,
        ),
      );

      expect(find.text('No signal in the tall grass'), findsOneWidget);
      await tester.ensureVisible(find.text('Retry'));
      await tester.pump();
      await tester.tap(find.text('Retry'));
      verify(() => cubit.retry()).called(1);
    });

    for (final (savedData, message) in [
      (PokedexSavedData.offline, 'Offline — showing saved data'),
      (PokedexSavedData.couldNotUpdate, "Showing saved data — couldn't update"),
    ]) {
      testWidgets('shows the ${savedData.name} banner above saved items', (
        tester,
      ) async {
        await pumpView(
          tester,
          _loaded(_items(2)).copyWith(savedData: () => savedData),
        );

        expect(find.text(message), findsOneWidget);
        expect(find.byType(PokemonCard), findsNWidgets(2));
      });
    }

    testWidgets('shows no banner for current items', (tester) async {
      await pumpView(tester, _loaded(_items(2)));

      expect(find.byType(NoticeBanner), findsNothing);
    });

    testWidgets('says offline at the bottom when the next page failed '
        'without network', (tester) async {
      await pumpView(
        tester,
        _loaded(_items(2)).copyWith(
          nextPageStatus: PokedexNextPageStatus.failure,
          nextPageFailure: () => PokedexFailure.offline,
        ),
      );

      expect(find.text("You're offline."), findsOneWidget);
      expect(find.text("Couldn't load more"), findsOneWidget);
    });

    testWidgets('says offline in the notice of a failed refresh', (
      tester,
    ) async {
      final items = _items(2);
      whenListen(
        cubit,
        Stream.fromIterable([
          _loaded(items).copyWith(refreshFailure: () => PokedexFailure.offline),
        ]),
        initialState: _loaded(items).copyWith(isRefreshing: true),
      );
      await tester.pumpApp(
        BlocProvider.value(value: cubit, child: const PokedexView()),
      );
      await tester.pump();

      expect(find.text("Couldn't refresh: you're offline."), findsOneWidget);
    });

    testWidgets('the refresh button calls refresh', (tester) async {
      await pumpView(tester, _loaded(_items(2)), showRefreshButton: true);

      await tester.tap(find.byTooltip('Refresh'));

      verify(() => cubit.refresh()).called(1);
    });

    testWidgets('the refresh button is disabled while refreshing', (
      tester,
    ) async {
      await pumpView(
        tester,
        _loaded(_items(2)).copyWith(isRefreshing: true),
        showRefreshButton: true,
      );

      await tester.tap(find.byTooltip('Refresh'));

      verifyNever(() => cubit.refresh());
    });

    testWidgets('pulling down refreshes the list', (tester) async {
      await pumpView(tester, _loaded(_items(4)));

      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      verify(() => cubit.refresh()).called(1);
    });

    testWidgets('keeps cards at least as tall as the phone card', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(700, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpView(tester, _loaded(_items(4)));

      final card = tester.getSize(find.byType(PokemonCard).first);
      expect(card.width, lessThan(173));
      expect(card.height, PokemonCard.minHeight);
    });

    for (final (width, columns) in [(390.0, 2), (700.0, 4), (1000.0, 5)]) {
      testWidgets('lays out $columns columns at $width dp', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pumpView(tester, _loaded(_items(12)));

        final cards = find.byType(PokemonCard);
        final firstRowTop = tester.getTopLeft(cards.first).dy;
        final inFirstRow = [
          for (var i = 0; i < cards.evaluate().length; i++)
            tester.getTopLeft(cards.at(i)).dy,
        ].where((top) => top == firstRowTop).length;
        expect(inFirstRow, columns);
      });
    }
  });
}
