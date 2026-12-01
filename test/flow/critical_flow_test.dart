import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../helpers/test_pokemon_images.dart';

/// The critical flow of the spec (F1, F2, F3) with every layer of the app
/// wired as `main` wires it: views, Cubits, router, repository, cache and
/// API client. Only the edges are fake: the HTTP transport, the
/// connectivity the system reports, the clock and the images.
///
/// Runs headless in `make check` and on a device or browser through
/// `integration_test/critical_flow_test.dart`.
void main() {
  group('Critical flow', () {
    late _FakePokeApi api;
    late _FakeConnectivity connectivity;
    late PokemonCache cache;
    late DateTime now;

    setUp(() async {
      api = _FakePokeApi();
      connectivity = _FakeConnectivity();
      cache = await PokemonCache.openInMemory();
      now = DateTime.utc(2026, 12);
    });

    /// Starts the app as `main` does. The cache outlives each launch, as
    /// the database on disk outlives the process.
    Future<void> launch(WidgetTester tester) async {
      final networkStatus = NetworkStatus(connectivity: connectivity);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider(
              create: (_) => PokemonRepository(
                apiClient: PokemonApiClient(
                  dio: Dio(BaseOptions(baseUrl: PokemonApiClient.baseUrl))
                    ..httpClientAdapter = api,
                ),
                cache: cache,
                now: () => now,
              ),
            ),
            RepositoryProvider.value(value: networkStatus),
            RepositoryProvider<PokemonImages>.value(
              // The animated model never loads here: the detail shows the
              // saved illustration, as it does without a network.
              value: TestPokemonImages()
                ..animatedFor = ((_, _) => const _FailingImage()),
            ),
            RepositoryProvider(
              create: (_) => FailureClassifier(networkStatus: networkStatus),
            ),
          ],
          child: const App(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openCard(WidgetTester tester, String name) async {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    Future<void> goBack(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Back to Pokédex'));
      await tester.pumpAndSettle();
    }

    testWidgets('online: list, detail and back without asking again', (
      tester,
    ) async {
      await launch(tester);

      expect(find.byType(PokedexPage), findsOneWidget);
      expect(find.text('Bulbasaur'), findsOneWidget);
      expect(find.text('Charmander'), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);

      await openCard(tester, 'Pikachu');
      expect(find.byType(PokemonDetailPage), findsOneWidget);
      expect(find.text('Pikachu'), findsOneWidget);
      expect(find.text('Base stats'), findsOneWidget);
      expect(find.text('Static'), findsOneWidget);

      await goBack(tester);
      expect(find.byType(PokedexPage), findsOneWidget);
      expect(find.text('Bulbasaur'), findsOneWidget);
      expect(api.requests, ['pokemon?limit=40&offset=0', 'pokemon/25/']);
    });

    testWidgets(
      'offline the next day: saved list and detail, offline state for the '
      'rest, and Retry once the network is back',
      (tester) async {
        await launch(tester);
        await openCard(tester, 'Pikachu');
        await goBack(tester);

        // Restart a day later in airplane mode: everything saved is stale.
        now = now.add(const Duration(hours: 25));
        api.online = false;
        connectivity.results = [ConnectivityResult.none];
        await launch(tester);

        expect(find.text('Bulbasaur'), findsOneWidget);
        expect(find.text('Pikachu'), findsOneWidget);
        expect(find.text('Offline — showing saved data'), findsOneWidget);

        await openCard(tester, 'Pikachu');
        expect(find.text('Base stats'), findsOneWidget);
        expect(find.text('Static'), findsOneWidget);
        expect(find.text('Offline — showing saved data'), findsOneWidget);
        await goBack(tester);

        await openCard(tester, 'Charmander');
        expect(find.text('Not in your saved Pokédex'), findsOneWidget);
        expect(find.text('Base stats'), findsNothing);

        // The network comes back.
        api.online = true;
        connectivity.results = [ConnectivityResult.wifi];
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('Not in your saved Pokédex'), findsNothing);
        expect(find.text('Charmander'), findsOneWidget);
        expect(find.text('Blaze'), findsOneWidget);
      },
    );

    testWidgets('a network with no Internet is not reported as offline', (
      tester,
    ) async {
      api.online = false;
      await launch(tester);

      expect(find.text("Can't reach the server"), findsOneWidget);
      expect(find.text('No signal in the tall grass'), findsNothing);
    });
  });
}

/// PokéAPI behind Dio: three Pokémon, a single page, and the details of
/// each, shaped as the real responses (see the fixtures of
/// `pokemon_api_client`). [online] false fails every request with no
/// response, as with no network.
class _FakePokeApi implements HttpClientAdapter {
  bool online = true;

  /// Path and query of every request that reached the network.
  final requests = <String>[];

  static const _pokemon = {
    1: ('bulbasaur', ['grass', 'poison'], 'overgrow'),
    4: ('charmander', ['fire'], 'blaze'),
    25: ('pikachu', ['electric'], 'static'),
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final uri = options.uri;
    final path = uri.path.replaceFirst('/api/v2/', '');
    requests.add(uri.hasQuery ? '$path?${uri.query}' : path);
    if (!online) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'No network',
      );
    }
    if (path == 'pokemon') return _json(_page());
    final id = int.tryParse(path.split('/')[1]);
    final pokemon = _pokemon[id];
    if (pokemon == null) return ResponseBody.fromString('', 404);
    return _json(_detail(id!, pokemon));
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody _json(Object body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  static Map<String, Object?> _page() => {
    'count': _pokemon.length,
    'next': null,
    'previous': null,
    'results': [
      for (final MapEntry(key: id, value: (name, _, _)) in _pokemon.entries)
        {'name': name, 'url': '${PokemonApiClient.baseUrl}pokemon/$id/'},
    ],
  };

  static Map<String, Object?> _detail(
    int id,
    (String, List<String>, String) pokemon,
  ) {
    final (name, types, ability) = pokemon;
    const sprites = 'https://raw.githubusercontent.com/PokeAPI/sprites/master';
    return {
      'id': id,
      'name': name,
      'height': 7,
      'weight': 69,
      'types': [
        for (final (index, type) in types.indexed)
          {
            'slot': index + 1,
            'type': {'name': type},
          },
      ],
      'stats': [
        for (final stat in const [
          'hp',
          'attack',
          'defense',
          'special-attack',
          'special-defense',
          'speed',
        ])
          {
            'base_stat': 50,
            'stat': {'name': stat},
          },
      ],
      'abilities': [
        {
          'is_hidden': false,
          'ability': {'name': ability},
        },
      ],
      'sprites': {
        'other': {
          'official-artwork': {
            'front_default':
                '$sprites/sprites/pokemon/other/official-artwork/$id.png',
          },
        },
      },
    };
  }
}

/// The network the system reports: Wi-Fi unless a test changes
/// [results].
class _FakeConnectivity implements Connectivity {
  List<ConnectivityResult> results = [ConnectivityResult.wifi];

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => results;

  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();
}

/// An image that never loads.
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
    Future.error(StateError('No image in this test')),
  );
}
