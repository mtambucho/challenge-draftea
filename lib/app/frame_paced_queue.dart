import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Runs jobs one at a time, each at least one frame after the previous one
/// ended, the newest first.
///
/// Spreads work that runs on the UI thread across frames, so many requests
/// at once never take a single frame. Newest first: during a fast scroll,
/// the cards that just entered the screen go before the ones already gone,
/// and [promote] moves a waiting job back to the front when it is asked for
/// again. A job that takes longer than its timeout fails, and the next one
/// runs.
class FramePacedQueue {
  final _waiting = <_Job>[];
  bool _draining = false;

  /// Whether the queue is running a job, has jobs waiting, or is waiting
  /// for the frame after the last one.
  @visibleForTesting
  bool get isBusy => _draining;

  /// Queues [job] under [key] and completes with its result, or fails with
  /// a [TimeoutException] if it takes longer than [timeout].
  ///
  /// A timeout does not cancel [job]. If it later succeeds, [onDiscard]
  /// releases its result instead of handing it to the caller.
  Future<T> run<T>(
    Object key,
    Future<T> Function() job, {
    required Duration timeout,
    void Function(T value)? onDiscard,
  }) {
    final result = Completer<T>();
    _waiting.add(
      _Job(key, () async {
        try {
          var timedOut = false;
          final pending = job().then((value) {
            if (timedOut) onDiscard?.call(value);
            return value;
          });
          result.complete(
            await pending.timeout(
              timeout,
              onTimeout: () {
                timedOut = true;
                throw TimeoutException('The queued job timed out.', timeout);
              },
            ),
          );
        } on Object catch (error, stackTrace) {
          result.completeError(error, stackTrace);
        }
      }),
    );
    unawaited(_drain());
    return result.future;
  }

  /// Moves the waiting job under [key], if any, to the front: it runs next.
  void promote(Object key) {
    final index = _waiting.lastIndexWhere((job) => job.key == key);
    if (index < 0 || index == _waiting.length - 1) return;
    _waiting.add(_waiting.removeAt(index));
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_waiting.isNotEmpty) {
        await _waiting.removeLast().run();
        await SchedulerBinding.instance.endOfFrame;
      }
    } finally {
      _draining = false;
    }
  }
}

class _Job {
  const new(this.key, this.run);

  final Object key;
  final Future<void> Function() run;
}
