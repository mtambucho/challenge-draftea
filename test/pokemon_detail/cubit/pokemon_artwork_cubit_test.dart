import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';

import '../../helpers/pokemon_detail_fixture.dart';

class _MockImages extends Mock implements PokemonImages;

void main() {
  group(PokemonArtworkCubit, () {
    const animatedUrl = 'https://example.com/scarlet-violet/25.webp';
    const artworkUrl = 'https://example.com/official-artwork/25.png';
    const size = 552;
    final animated = pokemonDetailFixture(
      artworkUrl: artworkUrl,
      animatedArtworkUrl: animatedUrl,
    );
    final still = pokemonDetailFixture(artworkUrl: artworkUrl);

    late PokemonImages images;

    void animatedLoads(Future<bool> Function() answer) =>
        when(() => images.loadsAnimated(any(), any()))
            .thenAnswer((_) => answer());
    void svgLoads(Future<bool> Function() answer) =>
        when(() => images.loadsSvg(any(), any())).thenAnswer((_) => answer());
    void bitmapLoads(Future<bool> Function() answer) =>
        when(() => images.loadsBitmap(any(), any()))
            .thenAnswer((_) => answer());

    setUp(() {
      images = _MockImages();
      animatedLoads(() async => true);
      svgLoads(() async => true);
      bitmapLoads(() async => true);
    });

    PokemonArtworkCubit build() => PokemonArtworkCubit(
      images: images,
      networkWait: const Duration(milliseconds: 20),
    );

    test('starts loading: the Pokéball waits', () {
      expect(build().state, const PokemonArtworkLoading());
    });

    group('show', () {
      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'without a Pokémon, keeps waiting and asks for no image',
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(null, decodeSize: size),
        expect: () => const [PokemonArtworkLoading()],
        verify: (_) => verifyZeroInteractions(images),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'with a network, shows the animated model at the decode size',
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(animated, decodeSize: size),
        expect: () => const [
          PokemonArtworkLoading(),
          PokemonArtworkAnimated(animatedUrl),
        ],
        verify: (_) {
          verify(() => images.loadsAnimated(animatedUrl, size)).called(1);
          verifyNever(() => images.loadsSvg(any(), any()));
        },
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'shows the SVG of the card when the animated model fails',
        setUp: () => animatedLoads(() async => false),
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(animated, decodeSize: size),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
        verify: (_) => verifyNever(() => images.loadsBitmap(any(), any())),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'shows the SVG for a detail without an animated model',
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(still, decodeSize: size),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(still.imageUrl),
        ],
        verify: (_) => verifyNever(() => images.loadsAnimated(any(), any())),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'without an SVG, shows the official artwork',
        setUp: () => svgLoads(() async => false),
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(still, decodeSize: size),
        expect: () => const [
          PokemonArtworkLoading(),
          PokemonArtworkBitmap(artworkUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'without an artwork in the detail, tries the one derived from the id',
        setUp: () => svgLoads(() async => false),
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(pokemonDetailFixture(), decodeSize: size),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkBitmap(pokemonDetailFixture().fallbackImageUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'without any image, shows the placeholder',
        setUp: () {
          svgLoads(() async => false);
          bitmapLoads(() async => false);
        },
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..show(still, decodeSize: size),
        expect: () => const [
          PokemonArtworkLoading(),
          PokemonArtworkUnavailable(),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'without a network, shows the SVG without trying the animated model',
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.none)
          ..show(animated, decodeSize: size),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
        verify: (_) => verifyNever(() => images.loadsAnimated(any(), any())),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'before the system answers about the network, waits for it',
        build: build,
        act: (cubit) async {
          cubit.show(animated, decodeSize: size);
          await Future<void>.delayed(const Duration(milliseconds: 5));
          verifyNever(() => images.loadsAnimated(any(), any()));
          cubit.networkChanged(DeviceNetwork.available);
        },
        expect: () => const [
          PokemonArtworkLoading(),
          PokemonArtworkAnimated(animatedUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'a system that never answers about the network gets the SVG',
        build: build,
        act: (cubit) => cubit.show(animated, decodeSize: size),
        wait: const Duration(milliseconds: 60),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
        verify: (_) => verifyNever(() => images.loadsAnimated(any(), any())),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'a load replaced by another one is ignored when it ends',
        build: build,
        act: (cubit) async {
          final first = Completer<bool>();
          animatedLoads(() => first.future);
          cubit
            ..networkChanged(DeviceNetwork.available)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.show(still, decodeSize: size);
          first.complete(true);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(still.imageUrl),
        ],
      );

      test('a page closed while an image loads ends quietly', () async {
        final svg = Completer<bool>();
        svgLoads(() => svg.future);
        final cubit = build()
          ..networkChanged(DeviceNetwork.available)
          ..show(still, decodeSize: size);
        await Future<void>.delayed(Duration.zero);

        await cubit.close();
        svg.complete(false);
        await Future<void>.delayed(Duration.zero);

        expect(cubit.state, const PokemonArtworkLoading());
        verifyNever(() => images.loadsBitmap(any(), any()));
      });
    });

    group('networkChanged', () {
      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'a network that comes back brings the animated model in',
        build: build,
        act: (cubit) async {
          cubit
            ..networkChanged(DeviceNetwork.none)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.networkChanged(DeviceNetwork.available);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
          const PokemonArtworkAnimated(animatedUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'keeps the still image when the animated model fails again',
        setUp: () => animatedLoads(() async => false),
        build: build,
        act: (cubit) async {
          cubit
            ..networkChanged(DeviceNetwork.none)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.networkChanged(DeviceNetwork.available);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
        verify: (_) =>
            verify(() => images.loadsAnimated(animatedUrl, size)).called(1),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'a network that comes back while the still image loads brings the '
        'animation in when it is ready',
        build: build,
        act: (cubit) async {
          final svg = Completer<bool>();
          svgLoads(() => svg.future);
          cubit
            ..networkChanged(DeviceNetwork.none)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.networkChanged(DeviceNetwork.available);
          await Future<void>.delayed(Duration.zero);
          verifyNever(() => images.loadsAnimated(any(), any()));
          svg.complete(true);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
          const PokemonArtworkAnimated(animatedUrl),
        ],
      );
    });

    group('reducedMotionChanged', () {
      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'with reduce motion, shows the SVG without trying the animated model',
        build: build,
        act: (cubit) => cubit
          ..networkChanged(DeviceNetwork.available)
          ..reducedMotionChanged(reduced: true)
          ..show(animated, decodeSize: size),
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
        verify: (_) => verifyNever(() => images.loadsAnimated(any(), any())),
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'turned on during the download of the animated model leaves the SVG',
        build: build,
        act: (cubit) async {
          final download = Completer<bool>();
          animatedLoads(() => download.future);
          cubit
            ..networkChanged(DeviceNetwork.available)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.reducedMotionChanged(reduced: true);
          download.complete(true);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'turned on with the animation on screen shows the SVG, without '
        'going back to loading',
        build: build,
        act: (cubit) async {
          cubit
            ..networkChanged(DeviceNetwork.available)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.reducedMotionChanged(reduced: true);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          const PokemonArtworkAnimated(animatedUrl),
          PokemonArtworkIllustration(animated.imageUrl),
        ],
      );

      blocTest<PokemonArtworkCubit, PokemonArtworkState>(
        'turned off brings the animation in',
        build: build,
        act: (cubit) async {
          cubit
            ..networkChanged(DeviceNetwork.available)
            ..reducedMotionChanged(reduced: true)
            ..show(animated, decodeSize: size);
          await Future<void>.delayed(Duration.zero);
          cubit.reducedMotionChanged(reduced: false);
        },
        expect: () => [
          const PokemonArtworkLoading(),
          PokemonArtworkIllustration(animated.imageUrl),
          const PokemonArtworkAnimated(animatedUrl),
        ],
      );
    });
  });
}
