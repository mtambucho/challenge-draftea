import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/network_status.dart';

class _MockConnectivity extends Mock implements Connectivity;

void main() {
  group(NetworkStatus, () {
    late Connectivity connectivity;
    late NetworkStatus status;

    setUp(() {
      connectivity = _MockConnectivity();
      status = NetworkStatus(connectivity: connectivity);
    });

    void reports(List<ConnectivityResult> results) {
      when(() => connectivity.checkConnectivity())
          .thenAnswer((_) async => results);
    }

    group('isOffline', () {
      test('is true when the system reports no network', () async {
        reports([ConnectivityResult.none]);

        expect(await status.isOffline(), isTrue);
      });

      test('is false with Wi-Fi, even without Internet access', () async {
        reports([ConnectivityResult.wifi]);

        expect(await status.isOffline(), isFalse);
      });

      test('is false when any network is available', () async {
        reports([ConnectivityResult.none, ConnectivityResult.mobile]);

        expect(await status.isOffline(), isFalse);
      });

      test('is false when the system reports nothing', () async {
        reports([]);

        expect(await status.isOffline(), isFalse);
      });

      test('is false when the system cannot be asked', () async {
        when(() => connectivity.checkConnectivity())
            .thenThrow(Exception('plugin missing'));

        expect(await status.isOffline(), isFalse);
      });

      testWidgets('is false when the system does not answer in time', (
        tester,
      ) async {
        when(() => connectivity.checkConnectivity())
            .thenAnswer((_) => Completer<List<ConnectivityResult>>().future);
        final answer = status.isOffline();
        await tester.pump(const Duration(seconds: 3));
        expect(await answer, isFalse);
      });
    });

    group('watchOffline', () {
      test('reports each change, once', () {
        when(() => connectivity.onConnectivityChanged).thenAnswer(
          (_) => Stream.fromIterable([
            [ConnectivityResult.wifi],
            [ConnectivityResult.mobile],
            [ConnectivityResult.none],
            [ConnectivityResult.none],
            [ConnectivityResult.wifi],
          ]),
        );

        expect(
          status.watchOffline(),
          emitsInOrder([false, true, false, emitsDone]),
        );
      });

      test('ignores a failure of the system stream', () {
        when(() => connectivity.onConnectivityChanged)
            .thenAnswer((_) => Stream.error(Exception('plugin missing')));

        expect(status.watchOffline(), emitsDone);
      });
    });
  });
}
