import 'package:path/path.dart' as p;
import 'package:sembast/sembast_io.dart';

/// Stores the database as a file (iOS, Android and desktop).
DatabaseFactory get platformDatabaseFactory => databaseFactoryIo;

/// The file [name] inside the directory that [directory] resolves.
Future<String> platformDatabasePath(
  Future<String> Function() directory,
  String name,
) async => p.join(await directory(), name);
