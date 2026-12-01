import 'package:bloc_test/bloc_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/design_system/design_system.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokedex/pokemon_detail/view/widgets/pokemon_detail_loading.dart';

import '../../helpers/helpers.dart';
import '../../helpers/pokemon_detail_fixture.dart';

class _MockCubit extends MockCubit<PokemonDetailState>
    implements PokemonDetailCubit;

void main() {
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

    testWidgets('shows a static skeleton while loading', (tester) async {
      await pump(tester, const PokemonDetailLoading());
      expect(find.byType(PokemonDetailLoadingView), findsOneWidget);
      expect(find.byType(SkeletonBox), findsWidgets);
      expect(find.text('Retry'), findsNothing);
    });
    for (final (failure, title) in [
      (PokemonDetailFailure.offline, 'Not in your saved Pokédex'),
      (PokemonDetailFailure.noResponse, "Can't reach the server"),
      (PokemonDetailFailure.badResponse, 'This one got away'),
    ]) {
      testWidgets('shows the ${failure.name} error and retries', (
        tester,
      ) async {
        await pump(tester, PokemonDetailError(failure));
        expect(find.text(title), findsOneWidget);
        await tester.tap(find.text('Retry'));
        verify(() => cubit.retry()).called(1);
      });
    }
    for (final (savedData, message) in [
      (PokemonDetailSavedData.offline, 'Offline — showing saved data'),
      (
        PokemonDetailSavedData.couldNotUpdate,
        "Showing saved data — couldn't update",
      ),
    ]) {
      testWidgets('shows the ${savedData.name} banner over saved data', (
        tester,
      ) async {
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(), savedData: savedData),
        );
        expect(find.text(message), findsOneWidget);
        expect(find.byType(NoticeBanner), findsOneWidget);
      });
    }
    testWidgets('shows no banner for current data', (tester) async {
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(find.byType(NoticeBanner), findsNothing);
    });
    testWidgets('not found offers the list link without Retry', (tester) async {
      await pump(tester, const PokemonDetailNotFound());
      expect(find.text('Pokémon not found'), findsOneWidget);
      expect(find.text('Back to Pokédex'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
    testWidgets('shows all data, static bars and hidden ability', (
      tester,
    ) async {
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(find.text('#025'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('Electric'), findsOneWidget);
      expect(find.text('0.4 m'), findsOneWidget);
      expect(find.text('6.0 kg'), findsOneWidget);
      expect(find.text('Total 320'), findsOneWidget);
      expect(find.byType(StatBar), findsNWidgets(6));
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
    testWidgets('missing artwork leaves the detail available', (tester) async {
      await pump(tester, PokemonDetailLoaded(pokemonDetailFixture()));
      expect(find.text('Artwork unavailable'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });
    group('artwork', () {
      const url = 'https://example.com/official-artwork/25.png';

      testWidgets('requests the artwork URL instead of the placeholder', (
        tester,
      ) async {
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: url)),
        );
        final image = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        expect(image.imageUrl, url);
        expect(find.text('Artwork unavailable'), findsNothing);
      });

      testWidgets('a failed download shows the placeholder', (tester) async {
        await pump(
          tester,
          PokemonDetailLoaded(pokemonDetailFixture(artworkUrl: url)),
        );
        final image = tester.widget<CachedNetworkImage>(
          find.byType(CachedNetworkImage),
        );
        final context = tester.element(find.byType(CachedNetworkImage));
        await tester.pumpApp(
          image.errorWidget!(context, url, Exception('download failed')),
        );
        expect(find.text('Artwork unavailable'), findsOneWidget);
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
  });
}
