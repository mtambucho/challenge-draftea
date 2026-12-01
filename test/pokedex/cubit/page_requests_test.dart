import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/pokedex/cubit/page_requests.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

void main() {
  group(PageRequests, () {
    late PageRequests requests;

    setUp(() => requests = PageRequests());

    group('invalidate', () {
      test('starts a new generation: the earlier one is no longer current', () {
        final before = requests.generation;
        expect(requests.isCurrent(before), isTrue);

        final after = requests.invalidate();

        expect(requests.isCurrent(before), isFalse);
        expect(requests.isCurrent(after), isTrue);
        expect(requests.generation, after);
      });

      test('cancels the streams being listened to', () async {
        var cancelled = false;
        final page = StreamController<Fetched<PokemonPage>>(
          onCancel: () => cancelled = true,
        );
        final results = requests.listen(page.stream);
        final next = results.moveNext();

        requests.invalidate();

        expect(await next, isFalse);
        expect(cancelled, isTrue);
      });
    });

    group('finish', () {
      test('stops listening to a request that is over', () async {
        var cancelled = false;
        final page = StreamController<Fetched<PokemonPage>>(
          onCancel: () => cancelled = true,
        );
        final results = requests.listen(page.stream);
        final next = results.moveNext();

        requests.finish(results);

        expect(await next, isFalse);
        expect(cancelled, isTrue);
      });
    });

    group('whileUpdating', () {
      test('reports a pending update only while it lasts', () async {
        final update = Completer<void>();
        expect(requests.hasPendingUpdates, isFalse);

        final done = requests.whileUpdating(() => update.future);
        expect(requests.hasPendingUpdates, isTrue);

        update.complete();
        await done;
        expect(requests.hasPendingUpdates, isFalse);
      });

      test('stops counting an update that fails', () async {
        await expectLater(
          requests.whileUpdating(() async => throw StateError('bug')),
          throwsStateError,
        );

        expect(requests.hasPendingUpdates, isFalse);
      });
    });
  });
}
