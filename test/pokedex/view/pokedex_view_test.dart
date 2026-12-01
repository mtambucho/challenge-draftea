import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokedex/view/pokedex_view.dart';
import 'package:pokedex/pokedex/view/widgets/pokedex_header.dart';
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

    testWidgets('the skeletons shimmer, all on the shared animation', (
      tester,
    ) async {
      await pumpView(tester, const PokedexState(status: PokedexStatus.loading));

      final shimmers = {
        for (final element in find.byType(SkeletonShimmerPaint).evaluate())
          (element.renderObject! as RenderSkeletonShimmer).shimmer,
      };
      expect(shimmers, hasLength(1));
      expect(shimmers.single!.animation.isAnimating, isTrue);
    });

    for (final (failure, title, body, icon) in [
      (
        const OfflineFailure(),
        'No signal in the tall grass',
        "You're offline and nothing is saved yet. Connect and we'll fetch "
            'your Pokédex.',
        Icons.cloud_off,
      ),
      (
        const NoResponseFailure(),
        "Can't reach the server",
        'Check your connection and try again.',
        Icons.dns,
      ),
      (
        const ServerFailure(),
        'Our Pokédex took a tumble',
        'Something broke on our side. Give it another go.',
        Icons.warning,
      ),
    ]) {
      testWidgets('shows the ${failure.runtimeType} state with its icon and '
          'Retry', (tester) async {
        await pumpView(
          tester,
          PokedexState(status: PokedexStatus.failure, failure: failure),
        );

        expect(find.text(title), findsOneWidget);
        expect(find.text(body), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        final disc = tester.widget<Container>(
          find
              .ancestor(of: find.byIcon(icon), matching: find.byType(Container))
              .first,
        );
        expect(
          (disc.decoration! as BoxDecoration).color,
          failure.colorIn(AppPalette.dark),
        );
      });
    }

    testWidgets('Retry on the error state calls retry', (tester) async {
      await pumpView(
        tester,
        const PokedexState(
          status: PokedexStatus.failure,
          failure: NoResponseFailure(),
        ),
      );

      await tester.tap(find.text('Retry'));

      verify(() => cubit.retry()).called(1);
    });

    testWidgets('shows the empty state without Retry', (tester) async {
      await pumpView(tester, _loaded(const []));

      expect(find.text('No Pokémon found'), findsOneWidget);
      expect(
        find.text('This patch of grass is empty. Refresh to check again.'),
        findsOneWidget,
      );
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

    testWidgets(
      'keeps the scrollbar visible on desktop browsers without scrolling',
      (tester) async {
        await pumpView(
          tester,
          _loaded([
            for (var id = 1; id <= 40; id++)
              PokemonListItem(id: id, name: 'pokemon-$id'),
          ]),
        );
        await tester.pumpAndSettle();

        final painter =
            tester
                    .widget<CustomPaint>(
                      find
                          .descendant(
                            of: find.byType(Scrollbar),
                            matching: find.byType(CustomPaint),
                          )
                          .first,
                    )
                    .foregroundPainter!
                as ScrollbarPainter;
        expect(painter.color, AppPalette.dark.textTertiary);
        expect(painter.thickness, 6);
        // Not faded out after the list settles without any scrolling.
        expect(painter.fadeoutOpacityAnimation.value, 1);
      },
      variant: TargetPlatformVariant.desktop(),
    );

    testWidgets('meets the tap-target and label guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpView(
        tester,
        _loaded(const [
          PokemonListItem(id: 1, name: 'bulbasaur'),
          PokemonListItem(id: 25, name: 'pikachu'),
        ]),
        showRefreshButton: true,
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(find.bySemanticsLabel('Refresh'), findsOneWidget);
      semantics.dispose();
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

    for (final (failure, body, icon) in [
      (const OfflineFailure(), "You're offline.", Icons.cloud_off),
      (const NoResponseFailure(), "Can't reach the server.", Icons.dns),
      (const ServerFailure(), "The next page didn't make it.", Icons.warning),
    ]) {
      testWidgets('keeps the items and shows the ${failure.runtimeType} '
          'footer with a 48 dp Retry', (tester) async {
        await pumpView(
          tester,
          _loaded(_items(2)).copyWith(
            nextPageStatus: PokedexNextPageStatus.failure,
            nextPageFailure: () => failure,
          ),
        );

        expect(find.byType(PokemonCard), findsNWidgets(2));
        expect(find.text("Couldn't load more"), findsOneWidget);
        expect(find.text(body), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        final disc = tester.widget<Container>(
          find
              .ancestor(of: find.byIcon(icon), matching: find.byType(Container))
              .first,
        );
        expect(
          (disc.decoration! as BoxDecoration).color,
          failure.colorIn(AppPalette.dark),
        );
        expect(
          tester.getSize(find.widgetWithText(FilledButton, 'Retry')).height,
          AppSizes.minTouchTarget,
        );

        await tester.tap(find.text('Retry'));

        verify(() => cubit.retry()).called(1);
      });
    }

    for (final (notice, label, icon) in [
      (
        SavedDataNotice.offline,
        'Offline — showing saved data',
        Icons.cloud_off,
      ),
      (
        SavedDataNotice.couldNotUpdate,
        "Showing saved data — couldn't update",
        Icons.sync_problem,
      ),
    ]) {
      testWidgets('shows the saved-data banner under the header for '
          '${notice.name}', (tester) async {
        await pumpView(
          tester,
          _loaded(_items(2)).copyWith(savedData: () => notice),
        );

        expect(find.text(label), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        expect(find.byType(PokemonCard), findsNWidgets(2));
        final title = tester.getBottomLeft(find.text('Pokédex'));
        final banner = tester.getRect(find.byType(SavedDataBanner));
        final firstCard = tester.getTopLeft(find.byType(PokemonCard).first);
        expect(banner.top, greaterThan(title.dy));
        expect(banner.bottom, lessThan(firstCard.dy));
      });
    }

    testWidgets('shows no saved-data banner over fresh data', (tester) async {
      await pumpView(tester, _loaded(_items(2)));

      expect(find.byType(SavedDataBanner), findsNothing);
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

    testWidgets('does not rebuild the cards when only the next-page status '
        'changes', (tester) async {
      final loaded = _loaded(_items(2));
      final loading = loaded.copyWith(
        nextPageStatus: PokedexNextPageStatus.loading,
      );
      whenListen(cubit, Stream.fromIterable([loading]), initialState: loaded);
      await tester.pumpApp(
        BlocProvider.value(
          value: cubit,
          child: const PokedexView(showRefreshButton: false),
        ),
      );
      final before = tester.widget(find.byType(PokemonCard).first);

      await tester.pump();

      expect(find.text('Loading more…'), findsOneWidget);
      expect(tester.widget(find.byType(PokemonCard).first), same(before));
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

    for (final (failure, message, icon) in [
      (
        const OfflineFailure(),
        "Couldn't refresh: you're offline.",
        Icons.cloud_off,
      ),
      (
        const NoResponseFailure(),
        "Couldn't refresh: can't reach the server.",
        Icons.dns,
      ),
      (
        const ServerFailure(),
        "Couldn't refresh: the server returned an error.",
        Icons.warning,
      ),
    ]) {
      testWidgets('shows a floating ${failure.runtimeType} notice and keeps '
          'the list usable when a refresh fails', (tester) async {
        final items = _items(2);
        whenListen(
          cubit,
          Stream.fromIterable([
            _loaded(items).copyWith(refreshFailure: () => failure),
          ]),
          initialState: _loaded(items).copyWith(isRefreshing: true),
        );
        await tester.pumpApp(
          BlocProvider.value(value: cubit, child: const PokedexView()),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
        expect(snackBar.behavior, SnackBarBehavior.floating);
        expect(snackBar.backgroundColor, AppPalette.dark.surface3);
        expect(
          snackBar.shape,
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.row),
          ),
        );
        final screen = tester.getRect(find.byType(Scaffold));
        final surface = find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(Material),
        );
        expect(
          screen.bottom - tester.getRect(surface.first).bottom,
          AppSpacing.xxl,
        );
        expect(
          tester.getSize(
            find
                .ancestor(
                  of: find.byIcon(icon),
                  matching: find.byType(Container),
                )
                .first,
          ),
          const Size.square(32),
        );
        expect(find.byType(PokemonCard).hitTestable(), findsNWidgets(2));
      });
    }

    testWidgets('the refresh button calls refresh', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpView(tester, _loaded(_items(2)), showRefreshButton: true);

      expect(
        tester.getSemantics(find.byType(IconButton)),
        isSemantics(
          label: 'Refresh',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byIcon(Icons.refresh));
      semantics.dispose();

      verify(() => cubit.refresh()).called(1);
    });

    testWidgets('the refresh button is idle with the refresh icon', (
      tester,
    ) async {
      await pumpView(tester, _loaded(_items(2)), showRefreshButton: true);

      final button = find.widgetWithIcon(IconButton, Icons.refresh);
      expect(button, findsOneWidget);
      expect(tester.widget<IconButton>(button).onPressed, isNotNull);
      expect(tester.getSize(button), const Size.square(48));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      // Right of the title, on the same row.
      final title = tester.getRect(find.text('Pokédex'));
      final buttonRect = tester.getRect(button);
      expect(buttonRect.left, greaterThan(title.right));
      expect(buttonRect.center.dy, closeTo(title.center.dy, 1));
    });

    testWidgets('the refresh button is disabled, announced as Refreshing and '
        'shows a lime spinner while refreshing', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpView(
        tester,
        _loaded(_items(2)).copyWith(isRefreshing: true),
        showRefreshButton: true,
      );

      final button = find.byType(IconButton);
      expect(tester.widget<IconButton>(button).onPressed, isNull);
      expect(
        tester.getSemantics(find.byType(IconButton)),
        isSemantics(
          label: 'Refreshing',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      expect(find.byIcon(Icons.refresh), findsNothing);
      final spinner = find.descendant(
        of: button,
        matching: find.byType(CircularProgressIndicator),
      );
      expect(tester.getSize(spinner), const Size.square(20));
      expect(
        tester.widget<CircularProgressIndicator>(spinner).color,
        AppPalette.dark.accent,
      );

      await tester.tap(button, warnIfMissed: false);

      verifyNever(() => cubit.refresh());
      semantics.dispose();
    });

    testWidgets('on Web there is no pull-to-refresh, only the button', (
      tester,
    ) async {
      await pumpView(tester, _loaded(_items(2)), showRefreshButton: true);

      expect(find.byType(RefreshIndicator), findsNothing);
    });

    testWidgets('on mobile there is pull-to-refresh and no button', (
      tester,
    ) async {
      await pumpView(tester, _loaded(_items(2)));

      expect(find.byType(RefreshIndicator), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('shows the button by default only on Web', (tester) async {
      when(() => cubit.state).thenReturn(_loaded(_items(2)));
      await tester.pumpApp(
        BlocProvider.value(value: cubit, child: const PokedexView()),
      );

      // Tests run on the Dart VM, where kIsWeb is false.
      expect(find.byIcon(Icons.refresh), findsNothing);
      expect(find.byType(RefreshIndicator), findsOneWidget);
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

      await pumpView(
        tester,
        _loaded(const [
          PokemonListItem(id: 151, name: 'mew'),
          PokemonListItem(id: 1, name: 'mew'),
        ]),
      );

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

    for (final (width, columns) in [(390.0, 1), (700.0, 2), (1000.0, 3)]) {
      testWidgets('lays out $columns columns at $width dp with text above '
          '1.5', (tester) async {
        tester.view.physicalSize = Size(width, 1600);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        await pumpView(tester, _loaded(_items(6)));

        final cards = find.byType(PokemonCard);
        final firstRowTop = tester.getTopLeft(cards.first).dy;
        final inFirstRow = [
          for (var i = 0; i < cards.evaluate().length; i++)
            tester.getTopLeft(cards.at(i)).dy,
        ].where((top) => top == firstRowTop).length;
        expect(inFirstRow, columns);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a long name makes its whole row taller, never the card '
        'shorter than 212', (tester) async {
      tester.view.physicalSize = const Size(700, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpView(
        tester,
        _loaded(const [
          PokemonListItem(id: 1, name: 'bulbasaur'),
          PokemonListItem(id: 10215, name: 'squawkabilly-yellow-plumage'),
          PokemonListItem(id: 3, name: 'venusaur'),
        ]),
      );

      final cards = find.byType(PokemonCard);
      final heights = [
        for (var i = 0; i < 3; i++) tester.getSize(cards.at(i)).height,
      ];
      expect(heights[1], greaterThan(PokemonCard.minHeight));
      expect(heights.toSet(), hasLength(1));
      expect(tester.takeException(), isNull);
    });

    group(PokedexHeader, () {
      final title = find.text('Pokédex');
      final badge = find.byKey(const Key('pokedexHeader_badge'));
      final divider = find.byKey(const Key('pokedexHeader_divider'));
      const ratio = PokedexHeader.collapsedTitleSize / 48;

      double opacityOf(WidgetTester tester, Finder finder) {
        final opacity = find.ancestor(
          of: finder,
          matching: find.byType(Opacity),
        );
        return tester.widget<Opacity>(opacity.first).opacity;
      }

      Future<void> scrollBy(WidgetTester tester, double distance) async {
        await tester.drag(find.byType(CustomScrollView), Offset(0, -distance));
        await tester.pump();
      }

      void reduceMotion(WidgetTester tester) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }

      testWidgets('starts expanded, with the badge and no divider', (
        tester,
      ) async {
        await pumpView(tester, _loaded(_items(40)));

        expect(tester.getSize(title).height, 52);
        expect(opacityOf(tester, badge), 1);
        expect(tester.widget<Opacity>(divider).opacity, 0);
        expect(
          tester.getTopLeft(find.byType(PokemonCard).first).dy,
          greaterThan(tester.getBottomLeft(title).dy),
        );
      });

      testWidgets('fades the badge out over the first 40 dp of scroll', (
        tester,
      ) async {
        await pumpView(tester, _loaded(_items(40)));

        await scrollBy(tester, AppMotion.headerBadgeFade / 2);
        expect(opacityOf(tester, badge), closeTo(0.5, 0.01));

        await scrollBy(tester, AppMotion.headerBadgeFade / 2);
        expect(find.byKey(const Key('pokedexHeader_badge')), findsOneWidget);
        expect(opacityOf(tester, badge), 0);
      });

      testWidgets('scales the title as it scrolls and docks it into a 64 dp '
          'bar with a divider', (tester) async {
        await pumpView(tester, _loaded(_items(40)));

        await scrollBy(tester, 40);
        final midway = tester.getRect(title).height;
        expect(midway, lessThan(52));
        expect(midway, greaterThan(52 * ratio));

        await scrollBy(tester, 600);
        final docked = tester.getRect(title);
        final bar = tester.getRect(divider);
        expect(docked.height, closeTo(52 * ratio, 0.01));
        expect(bar.bottom, PokedexHeader.collapsedHeight);
        expect(bar.height, 1);
        expect(tester.widget<Opacity>(divider).opacity, 1);
        // Centred in the bar, which stays on top of the scrolled cards.
        expect(docked.center.dy, closeTo(bar.bottom / 2, 1));
        expect(find.byType(PokemonCard).hitTestable(), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('keeps the refresh button in the bar', (tester) async {
        await pumpView(tester, _loaded(_items(40)), showRefreshButton: true);

        await scrollBy(tester, 600);
        final button = find.widgetWithIcon(IconButton, Icons.refresh);
        expect(
          tester.getCenter(button).dy,
          closeTo(PokedexHeader.collapsedHeight / 2, 1),
        );
        await tester.tap(button);
        verify(() => cubit.refresh()).called(1);
      });

      testWidgets('mirrors in right-to-left text', (tester) async {
        when(() => cubit.state).thenReturn(_loaded(_items(40)));
        await tester.pumpApp(
          Directionality(
            textDirection: TextDirection.rtl,
            child: BlocProvider.value(
              value: cubit,
              child: const PokedexView(showRefreshButton: true),
            ),
          ),
        );

        final button = tester.getRect(find.byType(IconButton));
        final heading = tester.getRect(title);
        final screen = tester.getSize(find.byType(PokedexView)).width;
        expect(button.right, lessThan(heading.left));
        expect(heading.right, closeTo(screen - button.left, 1));
      });

      testWidgets('with reduce motion it scrolls away whole, then the bar '
          'appears', (tester) async {
        reduceMotion(tester);
        await pumpView(tester, _loaded(_items(40)));
        final rest = tester.getRect(title);

        await scrollBy(tester, 40);
        final scrolled = tester.getRect(title);
        expect(scrolled.size, rest.size);
        expect(scrolled.top, closeTo(rest.top - 40, 0.01));
        expect(tester.widget<Opacity>(divider).opacity, 0);

        await scrollBy(tester, 600);
        expect(tester.getRect(title).height, closeTo(52 * ratio, 0.01));
        expect(tester.widget<Opacity>(divider).opacity, 1);
      });

      testWidgets('at 200 percent text it grows to fit, expanded and docked', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpView(tester, _loaded(_items(40)), showRefreshButton: true);

        expect(
          tester.getBottomLeft(badge).dy,
          lessThanOrEqualTo(tester.getTopLeft(title).dy),
        );
        expect(
          tester.getTopLeft(find.byType(PokemonCard).first).dy,
          greaterThan(tester.getBottomLeft(title).dy),
        );

        await scrollBy(tester, 1200);
        final bar = tester.getRect(divider);
        final docked = tester.getRect(title);
        expect(bar.bottom, greaterThanOrEqualTo(PokedexHeader.collapsedHeight));
        expect(docked.top, greaterThanOrEqualTo(0));
        expect(docked.bottom, lessThanOrEqualTo(bar.top));
        expect(tester.takeException(), isNull);
      });
    });
  });
}
