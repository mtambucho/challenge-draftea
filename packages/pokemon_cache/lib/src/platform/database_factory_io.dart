import 'package:sembast/sembast_io.dart';

/// Stores the database as a file (iOS, Android and desktop).
DatabaseFactory get platformDatabaseFactory => databaseFactoryIo;
