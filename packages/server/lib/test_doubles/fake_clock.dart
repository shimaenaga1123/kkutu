import 'dart:async';

import '../domain/ports/clock_port.dart';

class FakeClock implements ClockPort {
  FakeClock({DateTime? initial}) : _now = initial ?? DateTime.utc(2025, 1, 1);

  DateTime _now;
  final List<_ScheduledTask> _pending = [];
  int _idCounter = 0;

  @override
  DateTime now() => _now;

  @override
  Future<void> sleep(Duration duration) {
    if (duration < Duration.zero) {
      throw ArgumentError('duration must be non-negative');
    }
    final completer = Completer<void>();
    _schedule(_now.add(duration), () {
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  @override
  Stream<DateTime> ticks(Duration interval) {
    if (interval <= Duration.zero) {
      throw ArgumentError('interval must be positive');
    }
    late StreamController<DateTime> controller;
    int? activeTaskId;
    DateTime? lastTickAt;

    void scheduleNext() {
      final base = lastTickAt ?? _now;
      final fireAt = base.add(interval);
      activeTaskId = _schedule(fireAt, () {
        if (controller.isClosed) return;
        lastTickAt = fireAt;
        controller.add(fireAt);
        scheduleNext();
      });
    }

    controller = StreamController<DateTime>(
      onListen: scheduleNext,
      onCancel: () {
        if (activeTaskId != null) _cancel(activeTaskId!);
      },
    );
    return controller.stream;
  }

  Future<void> advance(Duration duration) async {
    if (duration < Duration.zero) {
      throw ArgumentError('duration must be non-negative');
    }
    final target = _now.add(duration);
    while (true) {
      _pending.sort((a, b) => a.fireAt.compareTo(b.fireAt));
      if (_pending.isEmpty || _pending.first.fireAt.isAfter(target)) break;
      final task = _pending.removeAt(0);
      _now = task.fireAt;
      task.fire();
      await _flushMicrotasks();
    }
    _now = target;
    await _flushMicrotasks();
  }

  void advanceSync(Duration duration) {
    if (duration < Duration.zero) {
      throw ArgumentError('duration must be non-negative');
    }
    final target = _now.add(duration);
    while (true) {
      _pending.sort((a, b) => a.fireAt.compareTo(b.fireAt));
      if (_pending.isEmpty || _pending.first.fireAt.isAfter(target)) break;
      final task = _pending.removeAt(0);
      _now = task.fireAt;
      task.fire();
    }
    _now = target;
  }

  Future<void> flush() => _flushMicrotasks();

  int get pendingCount => _pending.length;

  bool get hasPending => _pending.isNotEmpty;

  int _schedule(DateTime fireAt, void Function() fire) {
    final id = _idCounter++;
    _pending.add(_ScheduledTask(id: id, fireAt: fireAt, fire: fire));
    return id;
  }

  void _cancel(int id) {
    _pending.removeWhere((t) => t.id == id);
  }

  Future<void> _flushMicrotasks() async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.value();
    }
  }
}

class _ScheduledTask {
  _ScheduledTask({required this.id, required this.fireAt, required this.fire});

  final int id;
  final DateTime fireAt;
  final void Function() fire;
}
