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

    group('hasNetworkInterface', () {
      void reports(List<ConnectivityResult> results) {
        when(connectivity.checkConnectivity).thenAnswer((_) async => results);
      }

      test('is false when the system reports only none', () async {
        reports([ConnectivityResult.none]);
        expect(await status.hasNetworkInterface(), isFalse);
      });

      test('is true when the system reports nothing, since it did not say '
          'there is no network', () async {
        reports([]);
        expect(await status.hasNetworkInterface(), isTrue);
      });

      testWidgets('is true when the system does not answer in time', (
        tester,
      ) async {
        when(connectivity.checkConnectivity)
            .thenAnswer((_) => Completer<List<ConnectivityResult>>().future);
        final answer = status.hasNetworkInterface();
        await tester.pump(const Duration(seconds: 3));
        expect(await answer, isTrue);
      });

      for (final result in [
        ConnectivityResult.wifi,
        ConnectivityResult.mobile,
        ConnectivityResult.ethernet,
        ConnectivityResult.vpn,
        ConnectivityResult.other,
      ]) {
        test('is true with ${result.name}', () async {
          reports([result]);
          expect(await status.hasNetworkInterface(), isTrue);
        });
      }

      test('is true when the system cannot answer, so the app never claims '
          'to be offline without it', () async {
        when(connectivity.checkConnectivity).thenThrow(Exception('plugin'));
        expect(await status.hasNetworkInterface(), isTrue);
      });
    });
  });
}
