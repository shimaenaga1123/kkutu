import 'dart:async';

import '../domain/models/turn.dart';
import '../domain/ports/clock_port.dart';

class TimeoutScheduler {
  final ClockPort _clock;
  Future<void> Function()? onTimeout;
  int _armToken = 0;
  bool _disposed = false;

  TimeoutScheduler({required ClockPort clock}) : _clock = clock;

  void arm(Turn turn) {
    if (_disposed) return;
    final token = ++_armToken;
    final remaining = turn.deadline.difference(_clock.now());

    if (!remaining.isNegative && remaining != Duration.zero) {
      _clock.sleep(remaining).then((_) => _fire(token));
      return;
    }
    scheduleMicrotask(() => _fire(token));
  }

  void cancel() {
    _armToken++;
  }

  Future<void> dispose() async {
    _disposed = true;
    _armToken++;
  }

  void _fire(int token) {
    if (_disposed) return;
    if (token != _armToken) return;
    final cb = onTimeout;
    if (cb == null) return;
    cb();
  }
}
