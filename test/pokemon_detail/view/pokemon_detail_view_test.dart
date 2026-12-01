import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/browser_svg/browser_svg_image.dart';
import 'package:pokedex/app/cached_svg_loader.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/image_cache.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_artwork.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_hero.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_layout.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;

import '../../flutter_test_config.dart';
import '../../helpers/helpers.dart';
import '../../helpers/pokemon_detail_fixture.dart';

class _MockCubit extends MockCubit<PokemonDetailState>
    implements PokemonDetailCubit;

class _MockNetworkCubit extends MockCubit<DeviceNetwork>
    implements NetworkCubit;

/// The test SVG, once [ready] completes; it fails if [ready] fails.
class _LateSvg extends BytesLoader {
  const new(this.url, this.ready);

  final String url;
  final Future<void> ready;

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      ready.then((_) => TestSvg(url).loadBytes(context));

  @override
  Object cacheKey(BuildContext? context) => 'late:$url';
}

/// An SVG that does not exist, or cannot be downloaded.
class _FailingSvg extends BytesLoader {
  const new();

  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      Future.error(Exception('no svg'));
}

void main() {
  // Every test leaves the artwork loader as it found it, also when a test
  // outside the artwork group replaces it.
  final defaultImageFor = PokemonDetailArtwork.imageFor;
  final defaultAnimatedImageFor = PokemonDetailArtwork.animatedImageFor;
  final defaultSvgLoaderFor = svgLoaderFor;
  final defaultBrowserSvgImageFor = browserSvgImageFor;
  tearDown(() {
    PokemonDetailArtwork.imageFor = defaultImageFor;
    PokemonDetailArtwork.animatedImageFor = defaultAnimatedImageFor;
    svgLoaderFor = defaultSvgLoaderFor;
    browserSvgImageFor = defaultBrowserSvgImageFor;
  });

  group(PokemonDetailView, () {
    late PokemonDetailCubit cubit;
    setUp(() {
      cubit = _MockCubit();
      when(() => cubit.retry()).thenAnswer((_) async {});
    });
    Future<void> pump(
      WidgetTester tester,
      PokemonDetailState state, {
      double scale = 1,
    }) async {
      when(() => cubit.state).thenReturn(state);
      await tester.pumpApp(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: BlocProvider.value(
            value: cubit,
            child: const PokemonDetailView(),
          ),
        ),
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
    testWidgets('without any image, the placeholder comes out and the '
        'detail stays available', (tester) async {
      svgLoaderFor = (_) => const _FailingSvg();
      PokemonDetailArtwork.imageFor = (_, _) => const _FailingImage();
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Artwork unavailable'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
    group('artwork', () {
      const artworkUrl = 'https://example.com/official-artwork/25.png';
      const animatedUrl = 'https://example.com/scarlet-violet/25.webp';
      final animatedDetail = PokemonDetailLoaded(
        pokemonDetailFixture(
          artworkUrl: artworkUrl,
          animatedArtworkUrl: animatedUrl,
        ),
      );

      /// Loads every animated image with [image] and records the URLs.
      List<String> useAnimated(ImageProvider image) {
        final requested = <String>[];
        PokemonDetailArtwork.animatedImageFor = (url, _) {
          requested.add(url);
          return image;
        };
        return requested;
      }

      /// Loads every still bitmap with [image] and records the URLs.
      List<String> useImage(ImageProvider image) {
        final requested = <String>[];
        PokemonDetailArtwork.imageFor = (url, _) {
          requested.add(url);
          return image;
        };
        return requested;
      }

      Finder ball() => find.byKey(const Key('pokeballReveal_ball'));
      Finder light() => find.byKey(const Key('pokeballReveal_light'));
      Finder shown<T extends ImageProvider>() => find.byWidgetPredicate(
        (widget) => widget is Image && widget.image is T,
      );
      final svg = find.byType(SvgPicture);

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

      /// A network the test reports through [changes].
      NetworkCubit network(
        StreamController<DeviceNetwork> changes,
        DeviceNetwork initial,
      ) {
        final cubit = _MockNetworkCubit();
        whenListen(cubit, changes.stream, initialState: initial);
        return cubit;
      }

      Future<void> pumpWith(
        WidgetTester tester,
        PokemonDetailState state, {
        NetworkCubit? network,
      }) async {
        when(() => cubit.state).thenReturn(state);
        await tester.pumpApp(
          BlocProvider.value(value: cubit, child: const PokemonDetailView()),
          network: network,
        );
      }

      // Widget tests: creating the cache manager reaches a platform channel.
      testWidgets('loads a still artwork through the image cache, decoded at '
          'the size it is shown', (tester) async {
        final image = defaultImageFor(artworkUrl, 552);
        expect(image, isA<ResizeImage>());
        final resized = image as ResizeImage;
        expect(resized.width, 552);
        final cached = resized.imageProvider as CachedNetworkImageProvider;
        expect(cached.url, artworkUrl);
        expect(cached.cacheManager, same(pokemonImageCacheManager));
      });

      testWidgets('loads the animated model in memory only, decoded at the '
          'size it is shown', (tester) async {
        final image = defaultAnimatedImageFor(animatedUrl, 552);
        expect(image, isA<ResizeImage>());
        final resized = image as ResizeImage;
        expect(resized.width, 552);
        expect(resized.imageProvider, isA<NetworkImage>());
        expect((resized.imageProvider as NetworkImage).url, animatedUrl);
      });

      testWidgets('the Pokéball waits while the animated model loads', (
        tester,
      ) async {
        final requested = useAnimated(const _PendingImage());
        await pump(tester, animatedDetail);
        await tester.pump(const Duration(seconds: 1));
        expect(requested, [animatedUrl]);
        expect(ball(), findsOneWidget);
        expect(shown<_PendingImage>(), findsNothing);
        expect(svg, findsNothing);
      });

      testWidgets('with a network, the animated model comes out of the '
          'Pokéball', (tester) async {
        useAnimated(MemoryImage(_transparentPng));
        await pump(tester, animatedDetail);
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
        expect(svg, findsNothing);
      });

      testWidgets('keeps one wait from loading to loaded: an image that '
          'arrives during it opens when it ends', (tester) async {
        useAnimated(MemoryImage(_transparentPng));
        final loaded = StreamController<PokemonDetailState>();
        addTearDown(loaded.close);
        whenListen(
          cubit,
          loaded.stream,
          initialState: const PokemonDetailLoading(),
        );
        await tester.pumpApp(
          BlocProvider.value(value: cubit, child: const PokemonDetailView()),
        );
        await tester.pump(AppMotion.pokeballMinWait * 0.5);

        loaded.add(animatedDetail);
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

      testWidgets('releases its copy of the image, as a plain Image does', (
        tester,
      ) async {
        final held = (await tester.runAsync(
          () => decodeImageFromList(_transparentPng),
        ))!;
        addTearDown(held.dispose);

        /// Shows [widget], removes it and empties the image cache; returns
        /// how many copies of [held] are still open.
        Future<int> openAfter(Widget widget) async {
          await tester.pumpApp(widget);
          await tester.pumpAndSettle();
          await tester.pumpWidget(const SizedBox());
          imageCache
            ..clear()
            ..clearLiveImages();
          return held.debugGetOpenHandleStackTraces()!.length;
        }

        final baseline = await openAfter(Image(image: _HeldImage(held)));
        useAnimated(_HeldImage(held));
        when(() => cubit.state).thenReturn(animatedDetail);
        final detail = await openAfter(
          BlocProvider.value(value: cubit, child: const PokemonDetailView()),
        );
        expect(detail, baseline);
      });

      testWidgets('shows the SVG of the card when the animated model fails', (
        tester,
      ) async {
        useAnimated(const _FailingImage());
        final stills = useImage(MemoryImage(_transparentPng));
        await pump(tester, animatedDetail);
        await settle(tester);
        expect(svg, findsOneWidget);
        expect(shown<MemoryImage>(), findsNothing);
        expect(stills, isEmpty);
        expect(ball(), findsNothing);
      });

      testWidgets('shows the SVG of the card for a detail without an '
          'animated model', (tester) async {
        final animated = useAnimated(MemoryImage(_transparentPng));
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: artworkUrl)),
        );
        await settle(tester);
        expect(animated, isEmpty);
        expect(svg, findsOneWidget);
      });

      testWidgets('draws the SVG as a bitmap at the size of the square', (
        tester,
      ) async {
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: artworkUrl)),
        );
        await settle(tester);
        final picture = tester.widget<SvgPicture>(svg);
        expect(picture.renderingStrategy, RenderingStrategy.raster);
        expect(picture.width, PokemonDetailHeroFrame.artworkSize);
        expect(picture.height, PokemonDetailHeroFrame.artworkSize);
      });

      testWidgets('without a network, shows the SVG at once, without trying '
          'the animated model', (tester) async {
        final animated = useAnimated(const _PendingImage());
        final changes = StreamController<DeviceNetwork>();
        addTearDown(changes.close);
        await pumpWith(
          tester,
          animatedDetail,
          network: network(changes, DeviceNetwork.none),
        );
        await settle(tester);
        expect(animated, isEmpty);
        expect(svg, findsOneWidget);
      });

      testWidgets('before the system says whether there is a network, waits '
          'for it: with none, the SVG, without trying the animated model', (
        tester,
      ) async {
        final animated = useAnimated(MemoryImage(_transparentPng));
        final changes = StreamController<DeviceNetwork>();
        addTearDown(changes.close);
        await pumpWith(
          tester,
          animatedDetail,
          network: network(changes, DeviceNetwork.unknown),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(animated, isEmpty);

        changes.add(DeviceNetwork.none);
        await settle(tester);
        expect(animated, isEmpty);
        expect(svg, findsOneWidget);
      });

      testWidgets('with reduce motion, shows the SVG without trying the '
          'animated model', (tester) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        final animated = useAnimated(MemoryImage(_transparentPng));
        // Not [pump]: its own MediaQuery would drop "reduce motion".
        await pumpWith(tester, animatedDetail);
        await settle(tester);
        expect(animated, isEmpty);
        expect(svg, findsOneWidget);
      });

      testWidgets('when the network comes back, the animated model replaces '
          'the SVG', (tester) async {
        final animated = useAnimated(MemoryImage(_transparentPng));
        final changes = StreamController<DeviceNetwork>();
        addTearDown(changes.close);
        await pumpWith(
          tester,
          animatedDetail,
          network: network(changes, DeviceNetwork.none),
        );
        await settle(tester);
        expect(svg, findsOneWidget);

        changes.add(DeviceNetwork.available);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(animated, [animatedUrl]);
        expect(shown<MemoryImage>(), findsOneWidget);
        expect(svg, findsNothing);
      });

      void reduceMotion(WidgetTester tester, {required bool on}) {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: on);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
      }

      testWidgets('reduce motion turned on during the download of the '
          'animated model leaves the SVG', (tester) async {
        useAnimated(MemoryImage(_transparentPng));
        await pumpWith(tester, animatedDetail);
        await tester.pump();
        reduceMotion(tester, on: true);
        await tester.pump();
        await settle(tester);
        expect(shown<MemoryImage>(), findsNothing);
        expect(svg, findsOneWidget);
      });

      testWidgets('reduce motion turned on with the animation on screen '
          'shows the SVG, without the Pokéball coming back', (tester) async {
        useAnimated(MemoryImage(_transparentPng));
        await pumpWith(tester, animatedDetail);
        await settle(tester);
        expect(shown<MemoryImage>(), findsOneWidget);

        reduceMotion(tester, on: true);
        await tester.pump();
        expect(ball(), findsNothing);
        await tester.pump();
        expect(svg, findsOneWidget);
        expect(shown<MemoryImage>(), findsNothing);
        expect(ball(), findsNothing);
      });

      testWidgets('reduce motion turned off brings the animation in', (
        tester,
      ) async {
        reduceMotion(tester, on: true);
        final animated = useAnimated(MemoryImage(_transparentPng));
        await pumpWith(tester, animatedDetail);
        await settle(tester);
        expect(animated, isEmpty);

        reduceMotion(tester, on: false);
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
        expect(animated, [animatedUrl]);
        expect(shown<MemoryImage>(), findsOneWidget);
      });

      testWidgets('a network that comes back while the still image loads '
          'brings the animation in when it is ready', (tester) async {
        final animated = useAnimated(MemoryImage(_transparentPng));
        final svgReady = Completer<void>();
        svgLoaderFor = (url) => _LateSvg(url, svgReady.future);
        final changes = StreamController<DeviceNetwork>();
        addTearDown(changes.close);
        await pumpWith(
          tester,
          animatedDetail,
          network: network(changes, DeviceNetwork.none),
        );
        await tester.pump();

        changes.add(DeviceNetwork.available);
        await tester.pump();
        expect(animated, isEmpty);

        svgReady.complete();
        await tester.pump();
        await settle(tester);
        expect(animated, [animatedUrl]);
        expect(shown<MemoryImage>(), findsOneWidget);
      });

      testWidgets('a page closed while its SVG fails ends quietly', (
        tester,
      ) async {
        final failure = Completer<void>();
        svgLoaderFor = (url) => _LateSvg(url, failure.future);
        useImage(MemoryImage(_transparentPng));
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: artworkUrl)),
        );
        await tester.pump();

        await tester.pumpWidget(const SizedBox());
        failure.completeError(Exception('404'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      group('on Web', () {
        /// Has the browser draw every SVG with [image]; records each URL and
        /// size.
        List<(String, int)> useBrowserSvg(ImageProvider image) {
          final requested = <(String, int)>[];
          browserSvgImageFor = (url, size) {
            requested.add((url, size));
            return image;
          };
          return requested;
        }

        testWidgets('shows the SVG drawn by the browser, at the decode size, '
            'without flutter_svg', (tester) async {
          final compiled = <String>[];
          svgLoaderFor = (url) {
            compiled.add(url);
            return const _FailingSvg();
          };
          final svgs = useBrowserSvg(MemoryImage(_transparentPng));
          final stills = useImage(const _FailingImage());
          final detail = pokemonDetailFixture(artworkUrl: artworkUrl);
          await pump(tester, PokemonDetailLoaded(detail));
          await settle(tester);

          final ratio = MediaQuery.devicePixelRatioOf(
            tester.element(find.byType(PokemonDetailArtwork)),
          );
          final pixels = (PokemonDetailHeroFrame.artworkSize * ratio).round();
          expect(svgs, [(detail.imageUrl, pixels)]);
          expect(shown<MemoryImage>(), findsOneWidget);
          expect(svg, findsNothing);
          expect(compiled, isEmpty);
          expect(stills, isEmpty);
        });

        testWidgets('shows the official artwork when the browser cannot draw '
            'the SVG', (tester) async {
          useBrowserSvg(const _FailingImage());
          final stills = useImage(MemoryImage(_transparentPng));
          await pump(
            tester,
            PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: artworkUrl)),
          );
          await settle(tester);

          expect(stills, [artworkUrl]);
          expect(shown<MemoryImage>(), findsOneWidget);
        });
      });

      testWidgets('without an SVG, shows the official artwork', (tester) async {
        svgLoaderFor = (_) => const _FailingSvg();
        useAnimated(const _FailingImage());
        final stills = useImage(MemoryImage(_transparentPng));
        await pump(tester, animatedDetail);
        await settle(tester);
        expect(stills, [artworkUrl]);
        expect(shown<MemoryImage>(), findsOneWidget);
      });

      testWidgets('the Pokéball waits while the detail loads', (tester) async {
        await pump(tester, const PokemonDetailLoading());
        expect(ball(), findsOneWidget);
        expect(find.byType(PokemonDetailArtwork), findsOneWidget);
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
        await tester.pumpApp(
          BlocProvider.value(value: cubit, child: const PokemonDetailView()),
        );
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
        await tester.pumpApp(
          BlocProvider.value(value: cubit, child: const PokemonDetailView()),
        );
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

/// An image that is ready at once, from a [ui.Image] the test holds.
class _HeldImage extends ImageProvider<_HeldImage> {
  const new(this.image);
  final ui.Image image;

  @override
  Future<_HeldImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_HeldImage key, ImageDecoderCallback decode) =>
      OneFrameImageStreamCompleter(
        SynchronousFuture(ImageInfo(image: image.clone())),
      );
}
