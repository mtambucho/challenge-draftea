import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/images/frame_paced_queue.dart';

const _timeout = Duration(seconds: 2);

void main() {
  group(FramePacedQueue, () {
    group('run', () {
      testWidgets('disposes an image that arrives after its timeout', (
        tester,
      ) async {
        final queue = FramePacedQueue();
        final delayed = Completer<ui.Image>();
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder);
        final picture = recorder.endRecording();
        final image = picture.toImageSync(1, 1);
        picture.dispose();
        addTearDown(() {
          if (!image.debugDisposed) image.dispose();
        });
        final discarded = <ui.Image>[];
        final result = queue.run(
          'svg',
          () => delayed.future,
          timeout: _timeout,
          onDiscard: (value) {
            discarded.add(value);
            value.dispose();
          },
        );
        final failure = expectLater(result, throwsA(isA<TimeoutException>()));
        final next = queue.run('next', () async => 'next', timeout: _timeout);

        await tester.pump(_timeout);
        await failure;
        await tester.pump();
        expect(await next, 'next');

        delayed.complete(image);
        await tester.idle();
        expect(discarded, [image]);
        expect(image.debugDisposed, isTrue);
        await tester.pump();
      });

      testWidgets('keeps a result delivered before its timeout', (
        tester,
      ) async {
        final queue = FramePacedQueue();
        final discarded = <String>[];
        final result = queue.run(
          'svg',
          () async => 'image',
          timeout: _timeout,
          onDiscard: discarded.add,
        );

        await tester.idle();
        expect(await result, 'image');
        await tester.pump(_timeout);
        expect(discarded, isEmpty);
      });

      testWidgets('runs the first job at once and the next one a frame '
          'after it ends', (tester) async {
        final queue = FramePacedQueue();
        final started = <int>[];

        final first = queue.run(1, () async {
          started.add(1);
          return 'one';
        }, timeout: _timeout);
        final second = queue.run(2, () async {
          started.add(2);
          return 'two';
        }, timeout: _timeout);
        await tester.idle();

        expect(started, [1]);
        expect(await first, 'one');

        await tester.pump();
        await tester.idle();

        expect(started, [1, 2]);
        expect(await second, 'two');
      });

      testWidgets('runs the newest waiting job first', (tester) async {
        final queue = FramePacedQueue();
        final started = <int>[];
        for (var job = 1; job <= 3; job++) {
          queue
              .run(job, () async => started.add(job), timeout: _timeout)
              .ignore();
        }

        for (var frame = 0; frame < 3; frame++) {
          await tester.idle();
          await tester.pump();
        }

        expect(started, [1, 3, 2]);
      });

      testWidgets('fails with the error of its job and goes on with the next '
          'one', (tester) async {
        final queue = FramePacedQueue();

        final failing = queue.run<void>(
          1,
          () async => throw StateError('404'),
          timeout: _timeout,
        );
        final next = queue.run(2, () async => 'next', timeout: _timeout);
        await expectLater(failing, throwsStateError);
        await tester.pump();
        await tester.idle();

        expect(await next, 'next');
        await tester.pump();
        expect(queue.isBusy, isFalse);
      });

      testWidgets('fails a job that never ends once its timeout passes, and '
          'goes on with the next one', (tester) async {
        final queue = FramePacedQueue();
        final never = Completer<String>();

        final stuck = queue.run(1, () => never.future, timeout: _timeout);
        final next = queue.run(2, () async => 'next', timeout: _timeout);
        Object? failure;
        stuck.catchError((Object error) {
          failure = error;
          return '';
        }).ignore();

        await tester.pump(_timeout);
        expect(failure, isA<TimeoutException>());

        await tester.pump();
        await tester.idle();
        expect(await next, 'next');
      });
    });

    group('promote', () {
      testWidgets('moves a waiting job to the front', (tester) async {
        final queue = FramePacedQueue();
        final started = <int>[];
        for (var job = 1; job <= 4; job++) {
          queue
              .run(job, () async => started.add(job), timeout: _timeout)
              .ignore();
        }

        queue.promote(2);
        for (var frame = 0; frame < 4; frame++) {
          await tester.idle();
          await tester.pump();
        }

        expect(started, [1, 2, 4, 3]);
      });

      testWidgets('does nothing for a job that is not waiting', (tester) async {
        final queue = FramePacedQueue();
        final started = <int>[];
        for (var job = 1; job <= 2; job++) {
          queue
              .run(job, () async => started.add(job), timeout: _timeout)
              .ignore();
        }

        queue
          ..promote(1)
          ..promote(99);
        for (var frame = 0; frame < 2; frame++) {
          await tester.idle();
          await tester.pump();
        }

        expect(started, [1, 2]);
      });
    });
  });
}
