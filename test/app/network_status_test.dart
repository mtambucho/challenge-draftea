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

      test('is false when the system reports no interface at all', () async {
        reports([]);
        expect(await status.hasNetworkInterface(), isFalse);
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
