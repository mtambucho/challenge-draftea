import 'dart:async';
import 'dart:convert';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/failure/failure_view.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_artwork.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_layout.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';

import '../../flutter_test_config.dart';
import '../../helpers/helpers.dart';
import '../../helpers/pokemon_detail_fixture.dart';

class _MockCubit extends MockCubit<PokemonDetailState>
    implements PokemonDetailCubit;

void main() {
  late TestPokemonImages images;
  setUp(() => images = TestPokemonImages());

  group(PokemonDetailView, () {
    late PokemonDetailCubit cubit;
    setUp(() {
      cubit = _MockCubit();
      when(() => cubit.retry()).thenAnswer((_) async {});
    });

    Widget view() =>
        BlocProvider.value(value: cubit, child: const PokemonDetailView());

    Future<void> pump(
      WidgetTester tester,
      PokemonDetailState state, {
      double scale = 1,
    }) async {
      when(() => cubit.state).thenReturn(state);
      await tester.pumpApp(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: view(),
        ),
        images: images,
      );
    }

    testWidgets('shows a shimmering skeleton while loading', (tester) async {
      await pump(tester, const PokemonDetailLoading());
      expect(find.byType(PokemonDetailLoadingContent), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);
      final shimmer = tester
          .renderObject<RenderSkeletonShimmer>(
            find.byType(SkeletonShimmerPaint).first,
          )
          .shimmer;
      expect(shimmer?.animation.isAnimating, isTrue);
      expect(find.text('Retry'), findsNothing);
    });
    for (final (failure, title, body, icon) in [
      (
        const OfflineFailure(),
        'Not in your saved Pokédex',
        "You're offline and this Pokémon isn't saved on this device. Connect "
            'to see it.',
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
        'This one got away',
        "We couldn't load this Pokémon. Try again in a moment.",
        Icons.warning,
      ),
    ]) {
      testWidgets('shows the ${failure.runtimeType} state and retries', (
        tester,
      ) async {
        await pump(tester, PokemonDetailError(failure));
        expect(find.text(title), findsOneWidget);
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
      testWidgets('stacked: shows the ${notice.name} pill right of the back '
          'button', (tester) async {
        _setSize(tester, const Size(390, 844));
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(), savedData: notice),
        );
        expect(find.text(label), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        expect(find.text('Pikachu'), findsOneWidget);
        final back = tester.getRect(find.byIcon(Icons.arrow_back_rounded));
        final banner = tester.getRect(find.byType(SavedDataBanner));
        expect(banner.left, greaterThan(back.right));
        expect(banner.center.dy, closeTo(back.center.dy, 1));
      });

      testWidgets('side by side: shows the ${notice.name} pill at the top of '
          'the content pane', (tester) async {
        _setSize(tester, const Size(844, 390));
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(), savedData: notice),
        );
        expect(find.text(label), findsOneWidget);
        expect(find.byIcon(icon), findsOneWidget);
        final hero = tester.getRect(find.byType(PokemonDetailSideHero));
        final banner = tester.getRect(find.byType(SavedDataBanner));
        final number = tester.getRect(find.text('#025'));
        expect(banner.left, greaterThan(hero.right - AppRadius.sheet));
        expect(banner.bottom, lessThan(number.top));
        // It stays put while the content scrolls under it.
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byType(SavedDataBanner)), banner);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('shows no saved-data pill over fresh data', (tester) async {
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(find.byType(SavedDataBanner), findsNothing);
    });
    testWidgets('not found offers the list link without Retry', (tester) async {
      await pump(tester, const PokemonDetailNotFound());
      expect(find.text('Pokémon not found'), findsOneWidget);
      expect(find.text('Back to Pokédex'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
    testWidgets('hides the abilities section when there are none', (
      tester,
    ) async {
      await pump(
        tester,
        PokemonDetailLoaded(pokemonDetailFixture(abilities: const [])),
      );
      expect(find.text('Abilities'), findsNothing);
      expect(find.text('Base stats'), findsOneWidget);
    });

    testWidgets('shows all data, stat bars and hidden ability', (tester) async {
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(find.text('#025'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('Electric'), findsOneWidget);
      expect(find.text('0.4 m'), findsOneWidget);
      expect(find.text('6.0 kg'), findsOneWidget);
      expect(find.text('Total 320'), findsOneWidget);
      expect(find.byType(StatBar), findsNWidgets(6));
      // The bars fill top to bottom, one stagger step apart.
      expect(
        [
          for (final bar in tester.widgetList<StatBar>(find.byType(StatBar)))
            bar.order,
        ],
        [0, 1, 2, 3, 4, 5],
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -800),
      );
      await tester.pump();
      expect(find.text('Static'), findsOneWidget);
      expect(find.text('Lightning-Rod'), findsOneWidget);
      expect(find.text('Hidden'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    group('artwork', () {
      const artworkUrl = 'https://example.com/official-artwork/25.png';
      final loaded = PokemonDetailLoaded(
        pokemonDetailFixture(artworkUrl: artworkUrl),
      );

      /// Loads every bitmap with [image] and records the URLs.
      List<String> useImage(ImageProvider image) {
        final requested = <String>[];
        images.bitmapFor = (url, _) {
          if (!requested.contains(url)) requested.add(url);
          return image;
        };
        return requested;
      }

      Finder ball() => find.byKey(const Key('pokeballReveal_ball'));
      Finder light() => find.byKey(const Key('pokeballReveal_light'));
      Finder shown<T extends ImageProvider>() => find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is T,
      );

      /// Lets images decode and the Pokéball open completely.
      Future<void> settle(WidgetTester tester) async {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump();
        await tester.pump(AppMotion.pokeballMinWait);
        await tester.pump(AppMotion.pokeballOpen);
        await tester.pump(AppMotion.pokeballOpen);
      }

      testWidgets('the Pokéball waits while the detail loads', (tester) async {
        await pump(tester, const PokemonDetailLoading());
        expect(ball(), findsOneWidget);
        expect(find.byType(PokemonDetailArtwork), findsOneWidget);
      });

      testWidgets('the Pokéball waits while the artwork loads', (tester) async {
        final requested = useImage(const _PendingImage());
        await pump(tester, loaded);
        await tester.pump(const Duration(seconds: 1));
        expect(requested, [artworkUrl]);
        expect(ball(), findsOneWidget);
        expect(shown<_PendingImage>(), findsNothing);
      });

      testWidgets('the official artwork comes out of the Pokéball', (
        tester,
      ) async {
        useImage(MemoryImage(_transparentPng));
        await pump(tester, loaded);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        // The Pokéball always waits a moment, even for an image at hand.
        await tester.pump(AppMotion.pokeballMinWait);
        await tester.pump(AppMotion.pokeballOpen ~/ 2);
        expect(ball(), findsOneWidget);
        expect(light(), findsOneWidget);

        await tester.pump(AppMotion.pokeballOpen);
        expect(ball(), findsNothing);
        expect(shown<MemoryImage>(), findsOneWidget);
      });

      testWidgets('keeps one wait from loading to loaded: an image that '
          'arrives during it opens when it ends', (tester) async {
        useImage(MemoryImage(_transparentPng));
        final states = StreamController<PokemonDetailState>();
        addTearDown(states.close);
        whenListen(
          cubit,
          states.stream,
          initialState: const PokemonDetailLoading(),
        );
        await tester.pumpApp(view(), images: images);
        await tester.pump(AppMotion.pokeballMinWait * 0.5);

        states.add(loaded);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(ball(), findsOneWidget);
        expect(light(), findsNothing);

        // The wait does not start over when the data arrives.
        await tester.pump(AppMotion.pokeballMinWait * 0.5);
        await tester.pump(AppMotion.pokeballOpen ~/ 2);
        expect(light(), findsOneWidget);
        await tester.pump(AppMotion.pokeballOpen);
      });

      testWidgets('a revalidated detail with the same artwork keeps the '
          'image without opening the Pokéball again', (tester) async {
        final requested = useImage(MemoryImage(_transparentPng));
        final states = StreamController<PokemonDetailState>();
        addTearDown(states.close);
        whenListen(cubit, states.stream, initialState: loaded);
        await tester.pumpApp(view(), images: images);
        await settle(tester);
        expect(shown<MemoryImage>(), findsOneWidget);

        states.add(
          PokemonDetailLoaded(
            pokemonDetailFixture(artworkUrl: artworkUrl),
            savedData: SavedDataNotice.couldNotUpdate,
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.byType(SavedDataBanner), findsOneWidget);
        expect(ball(), findsNothing);
        expect(shown<MemoryImage>(), findsOneWidget);
        expect(requested, [artworkUrl]);
      });

      testWidgets('a revalidated detail with another artwork loads it and '
          'shows it', (tester) async {
        const newUrl = 'https://example.com/official-artwork/25-new.png';
        final requested = <String>[];
        // One image per URL, as the real image cache gives.
        images.bitmapFor = (url, _) {
          if (!requested.contains(url)) requested.add(url);
          return TestBitmap(url);
        };
        final states = StreamController<PokemonDetailState>();
        addTearDown(states.close);
        whenListen(cubit, states.stream, initialState: loaded);
        await tester.pumpApp(view(), images: images);
        await settle(tester);

        states.add(
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: newUrl)),
        );
        await tester.pump();
        await tester.pump();
        expect(requested, [artworkUrl, newUrl]);
        await settle(tester);
        expect(ball(), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Image && widget.image == const TestBitmap(newUrl),
          ),
          findsOneWidget,
        );
      });

      group('with an animated model', () {
        const animatedUrl = 'https://example.com/scarlet-violet/25.webp';
        final animatedDetail = PokemonDetailLoaded(
          pokemonDetailFixture(
            artworkUrl: artworkUrl,
            animatedArtworkUrl: animatedUrl,
          ),
        );

        testWidgets('the animated model comes out of the Pokéball', (
          tester,
        ) async {
          final animated = <String>[];
          images.animatedFor = (url, _) {
            if (!animated.contains(url)) animated.add(url);
            return MemoryImage(_transparentPng);
          };
          // The artwork never loads: what comes out is the model.
          final still = _CountingImage();
          images.bitmapFor = (_, _) => still;
          await pump(tester, animatedDetail);
          await settle(tester);
          expect(animated, [animatedUrl]);
          // The artwork is downloaded too, for the next visit offline.
          expect(still.loads, 1);
          expect(ball(), findsNothing);
          expect(shown<MemoryImage>(), findsOneWidget);
        });

        testWidgets('when it does not load, as without a network, the '
            'official artwork comes out', (tester) async {
          images.animatedFor = (_, _) => const _FailingImage();
          final stills = useImage(MemoryImage(_transparentPng));
          await pump(tester, animatedDetail);
          await settle(tester);
          expect(stills, [artworkUrl]);
          expect(shown<MemoryImage>(), findsOneWidget);
          expect(find.text('Artwork unavailable'), findsNothing);
        });

        testWidgets('the Pokéball waits while it loads', (tester) async {
          images.animatedFor = (_, _) => const _PendingImage();
          useImage(MemoryImage(_transparentPng));
          await pump(tester, animatedDetail);
          await tester.pump(const Duration(seconds: 2));
          // The artwork is not tried while the model may still load.
          expect(ball(), findsOneWidget);
          expect(shown<MemoryImage>(), findsNothing);
        });
      });

      testWidgets('without an artwork in the detail, asks for the official '
          'artwork by id', (tester) async {
        final requested = useImage(MemoryImage(_transparentPng));
        final detail = pokemonDetailFixture();
        await pump(tester, PokemonDetailLoaded(detail));
        expect(requested, [detail.fallbackImageUrl]);
        await settle(tester);
      });

      testWidgets('when the artwork does not load, the placeholder comes '
          'out and the detail stays available', (tester) async {
        useImage(const _FailingImage());
        await pump(tester, loaded);
        await settle(tester);
        await tester.pumpAndSettle();
        expect(ball(), findsNothing);
        expect(find.text('Artwork unavailable'), findsOneWidget);
        expect(find.text('Pikachu'), findsOneWidget);
        expect(find.text('Retry'), findsNothing);
      });
    });
    testWidgets('fits at 390 dp and 200 percent text without overlap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()), scale: 2);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -1600),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final height = tester.getRect(find.text('0.4 m'));
      final weight = tester.getRect(find.text('6.0 kg'));
      expect(height.bottom, lessThan(weight.top));
      final hp = tester.getRect(find.text('HP'));
      final atk = tester.getRect(find.text('ATK'));
      expect(hp.bottom, lessThan(atk.top));
    });

    testWidgets('keeps scrolling text clear of back at 200 percent', (
      tester,
    ) async {
      _setSize(tester, const Size(390, 844));
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()), scale: 2);
      final back = tester.getRect(find.byType(DetailBackButton));
      // Put the name at the back button's height. Only the part inside the
      // scroll viewport is painted and should remain clear of navigation.
      tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position
          .jumpTo(tester.getRect(_name).top - back.top - 8);
      await tester.pump();
      final visibleName = tester
          .getRect(_name)
          .intersect(tester.getRect(find.byType(SingleChildScrollView)));
      expect(visibleName.isEmpty, isFalse);
      expect(visibleName.overlaps(back), isFalse);
    });

    testWidgets('keeps a wrapped saved-data notice clear of scrolling text '
        'at 200 percent', (tester) async {
      _setSize(tester, const Size(390, 844));
      await pump(
        tester,
        PokemonDetailLoaded(
          pokemonDetailFixture(),
          savedData: SavedDataNotice.couldNotUpdate,
        ),
        scale: 2,
      );
      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      final banner = tester.getRect(find.byType(SavedDataBanner));
      final back = tester.getRect(find.byType(DetailBackButton));
      expect(banner.height, greaterThan(back.height));
      expect(viewport.top, greaterThanOrEqualTo(banner.bottom));
      expect(viewport.top, greaterThanOrEqualTo(back.bottom));
    });

    testWidgets('keeps the hero full bleed under the back button at the '
        'default text size', (tester) async {
      _setSize(tester, const Size(390, 844));
      await pump(
        tester,
        PokemonDetailLoaded(
          pokemonDetailFixture(),
          savedData: SavedDataNotice.couldNotUpdate,
        ),
      );
      final hero = tester.getRect(find.byType(PokemonDetailHero));
      expect(hero.top, 0);
      expect(tester.getRect(find.byType(SingleChildScrollView)).top, 0);
      final back = tester.getRect(find.byType(DetailBackButton));
      final banner = tester.getRect(find.byType(SavedDataBanner));
      expect(hero.contains(back.topLeft), isTrue);
      expect(hero.contains(banner.topLeft), isTrue);
    });

    testWidgets('keeps the scroll offset when the text size changes', (
      tester,
    ) async {
      _setSize(tester, const Size(390, 844));
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      ScrollPosition position() =>
          tester.state<ScrollableState>(find.byType(Scrollable)).position;
      position().jumpTo(200);
      await tester.pump();
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()), scale: 2);
      expect(position().pixels, 200);
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(position().pixels, 200);
    });

    group('layout by width', () {
      testWidgets('under 600 dp stacks the hero above the content', (
        tester,
      ) async {
        _setSize(tester, const Size(599, 844));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        expect(find.byType(PokemonDetailHero), findsOneWidget);
        expect(find.byType(PokemonDetailSideHero), findsNothing);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        final hero = tester.getRect(find.byType(PokemonDetailHero));
        expect(hero.width, 599);
        expect(hero.bottom, lessThanOrEqualTo(tester.getRect(_name).top));
      });

      for (final size in const [Size(600, 900), Size(844, 390)]) {
        testWidgets('at ${size.width.toInt()} dp puts the hero left of the '
            'scrolling content, full width', (tester) async {
          _setSize(tester, size);
          await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
          expect(find.byType(PokemonDetailHero), findsNothing);
          final hero = tester.getRect(find.byType(PokemonDetailSideHero));
          expect(hero.left, 0);
          expect(hero.height, size.height);
          expect(tester.getRect(_name).left, greaterThan(hero.right));
          expect(
            tester.getRect(find.byType(SingleChildScrollView)).right,
            size.width,
          );
        });
      }

      testWidgets('from 840 dp centres the layout at most 1120 dp wide', (
        tester,
      ) async {
        _setSize(tester, const Size(1440, 900));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        final hero = tester.getRect(find.byType(PokemonDetailSideHero));
        final pane = tester.getRect(find.byType(SingleChildScrollView));
        expect(hero.left, (1440 - 1120) / 2);
        expect(pane.right, 1440 - (1440 - 1120) / 2);
        expect(tester.getRect(_name).left, greaterThan(hero.right));
      });

      testWidgets('the loading skeleton follows the width too', (tester) async {
        _setSize(tester, const Size(844, 390));
        await pump(tester, const PokemonDetailLoading());
        final hero = tester.getRect(find.byType(PokemonDetailLoadingHero));
        final content = tester.getRect(
          find.byType(PokemonDetailLoadingContent),
        );
        expect(hero.left, 0);
        expect(hero.height, 390);
        expect(content.left, greaterThanOrEqualTo(hero.right));
        expect(find.byType(DetailBackButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'PageDown scrolls the detail while the back button has focus',
        (tester) async {
          double offset() => tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .pixels;
          for (final size in const [Size(390, 600), Size(1440, 500)]) {
            _setSize(tester, size);
            await tester.pumpWidget(const SizedBox());
            await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pump();
            expect(offset(), 0);

            await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
            await tester.pumpAndSettle();

            expect(offset(), greaterThan(0), reason: '$size');
          }
        },
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      );

      testWidgets('above 1120 dp the back button follows the centred frame, '
          'and stays at the edge on an error', (tester) async {
        _setSize(tester, const Size(1920, 900));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        expect(tester.getTopLeft(find.byType(DetailBackButton)).dx, 412);

        await tester.pumpWidget(const SizedBox());
        await pump(tester, const PokemonDetailError(ServerFailure()));
        expect(tester.getTopLeft(find.byType(DetailBackButton)).dx, 12);
      });

      testWidgets('the back button keeps keyboard focus across 600 dp', (
        tester,
      ) async {
        _setSize(tester, const Size(390, 844));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus;
        expect(
          focused!.context!.findAncestorWidgetOfExactType<DetailBackButton>(),
          isNotNull,
        );

        _setSize(tester, const Size(844, 390));
        await tester.pump();
        expect(find.byType(PokemonDetailSideHero), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, same(focused));

        _setSize(tester, const Size(390, 844));
        await tester.pump();
        expect(FocusManager.instance.primaryFocus, same(focused));
      });

      for (final size in const [
        Size(390, 844),
        Size(600, 900),
        Size(844, 390),
        Size(1440, 900),
      ]) {
        testWidgets('nothing overflows at ${size.width.toInt()}×'
            '${size.height.toInt()} with 200 percent text', (tester) async {
          _setSize(tester, size);
          for (final state in [
            const PokemonDetailLoading(),
            PokemonDetailLoaded(
              pokemonDetailFixture(),
              savedData: SavedDataNotice.couldNotUpdate,
            ),
          ]) {
            await tester.pumpWidget(const SizedBox());
            await pump(tester, state, scale: 2);
            expect(tester.takeException(), isNull);
            await tester.drag(
              find.byType(SingleChildScrollView),
              const Offset(0, -3000),
            );
            // The loading skeleton shimmers forever, so it never settles:
            // give the scroll time to end instead.
            if (state is PokemonDetailLoading) {
              await tester.pump(const Duration(seconds: 2));
            } else {
              await tester.pumpAndSettle();
            }
            expect(tester.takeException(), isNull);
          }
          expect(find.text('Lightning-Rod'), findsOneWidget);
          expect(find.text('Hidden'), findsOneWidget);
        });
      }

      for (final size in const [Size(390, 844), Size(844, 390)]) {
        testWidgets('meets the tap-target and label guidelines at '
            '${size.width.toInt()} dp', (tester) async {
          final semantics = tester.ensureSemantics();
          _setSize(tester, size);
          await pump(
            tester,
            PokemonDetailLoaded(
              pokemonDetailFixture(),
              savedData: SavedDataNotice.offline,
            ),
          );
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(
            tester.getSemantics(find.byType(DetailBackButton)),
            isSemantics(tooltip: 'Back to Pokédex', isButton: true),
          );
          semantics.dispose();
        });
      }

      testWidgets('the back button shows the focus ring with the keyboard', (
        tester,
      ) async {
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        BorderSide side() =>
            (tester
                        .widget<Material>(
                          find
                              .descendant(
                                of: find.byType(DetailBackButton),
                                matching: find.byType(Material),
                              )
                              .first,
                        )
                        .shape!
                    as OutlinedBorder)
                .side;
        expect(side().style, BorderStyle.none);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();

        expect(side().color, AppPalette.dark.focusRing);
        expect(side().width, AppSizes.focusRingWidth);
      });

      testWidgets('the back button keeps keyboard focus when the data '
          'arrives', (tester) async {
        whenListen(
          cubit,
          Stream<PokemonDetailState>.fromFuture(
            Future.delayed(
              const Duration(seconds: 1),
              () => PokemonDetailLoaded(pokemonDetailFixture()),
            ),
          ),
          initialState: const PokemonDetailLoading(),
        );
        await tester.pumpApp(view());
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus;
        bool onBackButton() => find
            .descendant(
              of: find.byType(DetailBackButton),
              matching: find.byElementPredicate(
                (element) =>
                    element == FocusManager.instance.primaryFocus?.context,
              ),
            )
            .evaluate()
            .isNotEmpty;
        expect(onBackButton(), isTrue);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump();

        expect(find.text('Pikachu'), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, same(focused));
        expect(onBackButton(), isTrue);
      });

      testWidgets('crossing a breakpoint keeps the scroll offset', (
        tester,
      ) async {
        double offset() => tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .pixels;
        _setSize(tester, const Size(390, 844));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        final before = offset();
        expect(before, greaterThan(0));

        _setSize(tester, const Size(844, 390));
        await tester.pumpAndSettle();
        expect(find.byType(PokemonDetailSideHero), findsOneWidget);
        expect(offset(), before);

        _setSize(tester, const Size(1200, 390));
        await tester.pumpAndSettle();
        expect(offset(), before);

        _setSize(tester, const Size(390, 844));
        await tester.pumpAndSettle();
        expect(find.byType(PokemonDetailHero), findsOneWidget);
        expect(offset(), before);
      });

      testWidgets('resizing during a drag keeps the current scroll offset', (
        tester,
      ) async {
        _setSize(tester, const Size(390, 844));
        await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(SingleChildScrollView)),
        );
        await gesture.moveBy(const Offset(0, -200));
        await tester.pump();
        final before = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position
            .pixels;
        expect(before, greaterThan(0));
        _setSize(tester, const Size(844, 390));
        await tester.pump();
        expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .pixels,
          before,
        );
        await gesture.up();
        await tester.pumpAndSettle();
      });

      testWidgets('a loading error keeps keyboard focus on back', (
        tester,
      ) async {
        whenListen(
          cubit,
          Stream<PokemonDetailState>.fromFuture(
            Future.delayed(
              const Duration(seconds: 1),
              () => const PokemonDetailError(ServerFailure()),
            ),
          ),
          initialState: const PokemonDetailLoading(),
        );
        await tester.pumpApp(view());
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus;
        expect(
          focused!.context!.findAncestorWidgetOfExactType<DetailBackButton>(),
          isNotNull,
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('This one got away'), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, same(focused));
      });
    });
  });
}

final Finder _name = find.text('Pikachu');

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// A 1 × 1 transparent PNG.
final Uint8List _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwACh'
  'wGA60e6kgAAAABJRU5ErkJggg==',
);

/// An image that never finishes loading.
class _PendingImage extends ImageProvider<_PendingImage> {
  const new();

  @override
  Future<_PendingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _PendingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}

/// An image whose download fails.
class _FailingImage extends ImageProvider<_FailingImage> {
  const new();

  @override
  Future<_FailingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImage key,
    ImageDecoderCallback decode,
  ) => OneFrameImageStreamCompleter(
    Future<ImageInfo>.error(Exception('download failed')),
  );
}

/// An image that never finishes and counts how many times it is loaded.
class _CountingImage extends ImageProvider<_CountingImage> {
  int loads = 0;

  @override
  Future<_CountingImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _CountingImage key,
    ImageDecoderCallback decode,
  ) {
    loads++;
    return OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
  }
}
