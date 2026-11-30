import 'dart:convert';
import 'dart:io';

/// Raw text of a fixture in `test/fixtures/`, taken from a real response.
String fixtureText(String name) =>
    File('test/fixtures/$name').readAsStringSync();

/// Decoded JSON of a fixture in `test/fixtures/`.
Object? fixtureJson(String name) => jsonDecode(fixtureText(name));
