import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/frame_paced_queue.dart';

void main() {
  group(FramePacedQueue, () {
    group('run', () {
      testWidgets('runs the first job at once and the next one a frame '
          'after it ends', (tester) async {
        final queue = FramePacedQueue();
        final started = <int>[];

        final first = queue.run(() async {
          started.add(1);
          return 'one';
        });
        final second = queue.run(() async {
          started.add(2);
          return 'two';
        });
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
          queue.run(() async => started.add(job)).ignore();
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

        final failing = queue.run<void>(() async => throw StateError('404'));
        final next = queue.run(() async => 'next');
        await expectLater(failing, throwsStateError);
        await tester.pump();
        await tester.idle();

        expect(await next, 'next');
        await tester.pump();
        expect(queue.isBusy, isFalse);
      });
    });
  });
}
