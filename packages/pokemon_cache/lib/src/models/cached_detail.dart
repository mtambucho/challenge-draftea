import 'package:equatable/equatable.dart';

/// A saved Pokémon detail, keyed by its [id].
///
/// The cache does not know the detail model: [fields] holds the displayed
/// fields as the repository serialises them. Changing their shape in an
/// incompatible way requires a new schema version.
final class CachedDetail extends Equatable {
  /// Creates a saved detail. The top level of [fields] is copied; nested
  /// lists and maps are not, so they must not change afterwards.
  new({
    required this.id,
    required Map<String, Object?> fields,
    required this.fetchedAt,
  }) : fields = Map.unmodifiable(fields);

  /// Pokémon identifier.
  final int id;

  /// Displayed fields. Values must be JSON compatible: null, bool, num,
  /// String, and lists or maps with String keys of those.
  ///
  /// Read numbers as `num`: a whole double can come back as an int (for
  /// example 1.0 from IndexedDB in a WebAssembly build).
  final Map<String, Object?> fields;

  /// When the detail was fetched from the network. Stored with millisecond
  /// precision and returned in UTC.
  final DateTime fetchedAt;

  @override
  List<Object?> get props => [id, fields, fetchedAt];
}
