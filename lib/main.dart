import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/app_bloc_observer.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/images/cached_svg_loader.dart';
import 'package:pokedex/app/images/pokemon_images.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The only place in `lib/` that creates the data clients.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  svg.cache.maximumSize = SvgCacheLimits.maxEntries;

  final repository = PokemonRepository(
    apiClient: PokemonApiClient(),
    cache: await _openCache(),
  );

  final networkStatus = NetworkStatus();

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: repository),
        RepositoryProvider.value(value: networkStatus),
        RepositoryProvider(create: (_) => PokemonImages.platform()),
        RepositoryProvider(
          create: (_) => FailureClassifier(networkStatus: networkStatus),
        ),
      ],
      child: const App(),
    ),
  );
}

/// Opens the local cache: a file on iOS and Android, IndexedDB on Web.
///
/// If the storage cannot be opened, the app still starts with a cache in
/// memory: it works online, but nothing survives a restart (decision D26).
Future<PokemonCache> _openCache() async {
  try {
    return await PokemonCache.open(
      directory: () async => (await getApplicationSupportDirectory()).path,
    );
  } on PokemonCacheException {
    return await PokemonCache.openInMemory();
  }
}
