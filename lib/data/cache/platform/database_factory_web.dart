import 'package:sembast_web/sembast_web.dart';

/// Stores the database in IndexedDB.
DatabaseFactory get platformDatabaseFactory => databaseFactoryWeb;

/// The IndexedDB database [name]. There are no folders on the web, so
/// [directory] is never called.
Future<String> platformDatabasePath(
  Future<String> Function() directory,
  String name,
) async => name;
