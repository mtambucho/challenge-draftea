import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:test/test.dart';

import '../helpers/fixtures.dart';

class _MockDio extends Mock implements Dio;

class _FakeOptions extends Fake implements Options;

void main() {
  group(PokemonApiClient, () {
    late Dio dio;
    late PokemonApiClient client;

    final requestOptions = RequestOptions(path: 'pokemon');

    setUpAll(() => registerFallbackValue(_FakeOptions()));

    setUp(() {
      dio = _MockDio();
      client = PokemonApiClient(dio: dio);
    });

    void answer(Future<Response<String>> Function() response) {
      when(
        () => dio.get<String>(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => response());
    }

    void fail(DioExceptionType type, {int? statusCode}) {
      answer(
        () => Future.error(
          DioException(
            requestOptions: requestOptions,
            type: type,
            response: statusCode == null
                ? null
                : Response(
                    requestOptions: requestOptions,
                    statusCode: statusCode,
                  ),
          ),
        ),
      );
    }

    group('getPokemon', () {
      test('requests the id path and parses the detail', () async {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: fixtureText('pokemon_detail_one_type.json'),
          ),
        );
        final detail = await client.getPokemon(25);
        expect(detail.name, 'pikachu');
        verify(
          () => dio.get<String>('pokemon/25/', options: any(named: 'options')),
        ).called(1);
      });
      for (final status in [404, 500, 429]) {
        test('preserves detail HTTP status $status', () {
          fail(DioExceptionType.badResponse, statusCode: status);
          expect(
            client.getPokemon(25),
            throwsA(
              isA<PokemonApiHttpException>().having(
                (e) => e.statusCode,
                'statusCode',
                status,
              ),
            ),
          );
        });
      }
      test('translates connection failure', () {
        fail(DioExceptionType.connectionTimeout);
        expect(
          client.getPokemon(25),
          throwsA(isA<PokemonApiConnectionException>()),
        );
      });
      test('rejects malformed detail JSON', () {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: fixtureText('pokemon_detail_invalid.json'),
          ),
        );
        expect(
          client.getPokemon(25),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });
    });

    group('getPokemonList', () {
      test('requests the pokemon path with limit and offset', () async {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: fixtureText('pokemon_list_page.json'),
          ),
        );

        await client.getPokemonList(limit: 40, offset: 80);

        verify(
          () => dio.get<String>(
            'pokemon',
            queryParameters: {'limit': 40, 'offset': 80},
            options: any(named: 'options'),
          ),
        ).called(1);
      });

      test('returns the parsed page on a 200 response', () async {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: fixtureText('pokemon_list_page.json'),
          ),
        );

        final page = await client.getPokemonList(limit: 40, offset: 0);

        expect(page.results.map((entry) => entry.id), [1, 2, 3]);
        expect(page.hasNext, isTrue);
      });

      for (final type in [
        DioExceptionType.connectionError,
        DioExceptionType.connectionTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.unknown,
      ]) {
        test('throws a connection exception on ${type.name}', () {
          fail(type);

          expect(
            client.getPokemonList(limit: 40, offset: 0),
            throwsA(isA<PokemonApiConnectionException>()),
          );
        });
      }

      for (final status in [404, 500, 503]) {
        test('throws an http exception with the status on $status', () {
          fail(DioExceptionType.badResponse, statusCode: status);

          expect(
            client.getPokemonList(limit: 40, offset: 0),
            throwsA(
              isA<PokemonApiHttpException>().having(
                (error) => error.statusCode,
                'statusCode',
                status,
              ),
            ),
          );
        });
      }

      test('throws an http exception on a 2xx other than 200', () {
        answer(
          () async => Response(requestOptions: requestOptions, statusCode: 204),
        );

        expect(
          client.getPokemonList(limit: 40, offset: 0),
          throwsA(isA<PokemonApiHttpException>()),
        );
      });

      test('throws a format exception when the body is not JSON', () {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: '<html>maintenance</html>',
          ),
        );

        expect(
          client.getPokemonList(limit: 40, offset: 0),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('throws a format exception when the JSON has the wrong shape', () {
        answer(
          () async => Response(
            requestOptions: requestOptions,
            statusCode: 200,
            data: fixtureText('pokemon_list_invalid.json'),
          ),
        );

        expect(
          client.getPokemonList(limit: 40, offset: 0),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });
    });
  });
}
