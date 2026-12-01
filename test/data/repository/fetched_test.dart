import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/data/repository/repository.dart';

void main() {
  group(Fetched, () {
    test('a value without marks is current and from the network', () {
      const result = Fetched(1);

      expect(result.isFromCache, isFalse);
      expect(result.isStale, isFalse);
      expect(result.isRevalidating, isFalse);
    });

    test('a value being revalidated comes from the cache and is not '
        'stale', () {
      const result = Fetched(1, isRevalidating: true);

      expect(result.isFromCache, isTrue);
      expect(result.isStale, isFalse);
    });

    test('a stale value comes from the cache', () {
      const result = Fetched(1, staleBecause: PokemonNoResponseException());

      expect(result.isFromCache, isTrue);
      expect(result.isStale, isTrue);
      expect(result.isRevalidating, isFalse);
    });

    test('tells a value being revalidated from a current saved value', () {
      expect(
        const Fetched(1, isRevalidating: true),
        isNot(const Fetched(1, isFromCache: true)),
      );
      expect(
        const Fetched(1, isRevalidating: true),
        const Fetched(1, isRevalidating: true),
      );
    });
  });
}
