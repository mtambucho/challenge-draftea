import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Runs jobs one at a time, each at least one frame after the previous one
/// ended, the newest first.
///
/// Spreads work that runs on the UI thread across frames, so many requests
/// at once never take a single frame. Newest first: during a fast scroll,
/// the cards that just entered the screen go before the ones already gone.
class FramePacedQueue {
  final _waiting = <Future<void> Function()>[];
  bool _draining = false;

  /// Whether a job is running or waiting.
  @visibleForTesting
  bool get isBusy => _draining;

  /// Queues [job] and completes with its result.
  Future<T> run<T>(Future<T> Function() job) {
    final result = Completer<T>();
    _waiting.add(() async {
      try {
        result.complete(await job());
      } on Object catch (error, stackTrace) {
        result.completeError(error, stackTrace);
      }
    });
    unawaited(_drain());
    return result.future;
  }

  Future<void> _drain() async {
    if (_draining) return;
    _draining = true;
    try {
      while (_waiting.isNotEmpty) {
        await _waiting.removeLast()();
        await SchedulerBinding.instance.endOfFrame;
      }
    } finally {
      _draining = false;
    }
  }
}
