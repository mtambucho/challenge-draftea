import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/network/network_cubit.dart';
import 'package:pokedex/app/network_status.dart';

class _MockNetworkStatus extends Mock implements NetworkStatus;

void main() {
  group(NetworkCubit, () {
    late NetworkStatus networkStatus;
    late StreamController<bool> changes;

    setUp(() {
      networkStatus = _MockNetworkStatus();
      changes = StreamController<bool>();
      when(() => networkStatus.watchOffline())
          .thenAnswer((_) => changes.stream);
    });

    // Not awaited: a controller nobody listens to never finishes closing.
    tearDown(() => unawaited(changes.close()));

    test('starts unknown, until the system answers', () {
      expect(
        NetworkCubit(networkStatus: networkStatus).state,
        DeviceNetwork.unknown,
      );
    });

    group('watch', () {
      blocTest<NetworkCubit, DeviceNetwork>(
        'reports no network when the system says so',
        setUp: () =>
            when(() => networkStatus.isOffline()).thenAnswer((_) async => true),
        build: () => NetworkCubit(networkStatus: networkStatus),
        act: (cubit) => cubit.watch(),
        expect: () => [DeviceNetwork.none],
      );

      blocTest<NetworkCubit, DeviceNetwork>(
        'reports a network when the system says so',
        setUp: () =>
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => false),
        build: () => NetworkCubit(networkStatus: networkStatus),
        act: (cubit) => cubit.watch(),
        expect: () => [DeviceNetwork.available],
      );

      blocTest<NetworkCubit, DeviceNetwork>(
        'follows the changes the system reports',
        setUp: () =>
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => false),
        build: () => NetworkCubit(networkStatus: networkStatus),
        act: (cubit) async {
          await cubit.watch();
          changes
            ..add(true)
            ..add(false);
        },
        expect: () => [
          DeviceNetwork.available,
          DeviceNetwork.none,
          DeviceNetwork.available,
        ],
      );

      blocTest<NetworkCubit, DeviceNetwork>(
        'a change reported before the first answer wins over it',
        setUp: () =>
            when(() => networkStatus.isOffline()).thenAnswer((_) async {
              changes.add(false);
              await Future<void>.delayed(Duration.zero);
              return true;
            }),
        build: () => NetworkCubit(networkStatus: networkStatus),
        act: (cubit) => cubit.watch(),
        expect: () => [DeviceNetwork.available],
      );

      blocTest<NetworkCubit, DeviceNetwork>(
        'listens once, however many times it is called',
        setUp: () =>
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => false),
        build: () => NetworkCubit(networkStatus: networkStatus),
        act: (cubit) async {
          await cubit.watch();
          await cubit.watch();
        },
        verify: (_) => verify(() => networkStatus.watchOffline()).called(1),
      );

      test('stops listening when closed', () async {
        when(() => networkStatus.isOffline()).thenAnswer((_) async => false);
        final cubit = NetworkCubit(networkStatus: networkStatus);
        await cubit.watch();
        await cubit.close();

        expect(changes.hasListener, isFalse);
      });
    });
  });
}
