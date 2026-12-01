import 'dart:convert';
import 'dart:io';

/// Raw text of a fixture in `test/data/api/fixtures/`, taken from a real response.
String fixtureText(String name) =>
    File('test/data/api/fixtures/$name').readAsStringSync();

/// Decoded JSON of a fixture in `test/data/api/fixtures/`.
Object? fixtureJson(String name) => jsonDecode(fixtureText(name));
