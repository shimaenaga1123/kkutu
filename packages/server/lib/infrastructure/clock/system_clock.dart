import '../../domain/ports/clock_port.dart';

class SystemClock implements ClockPort {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();

  @override
  Future<void> sleep(Duration duration) => Future.delayed(duration);

  @override
  Stream<DateTime> ticks(Duration interval) async* {
    while (true) {
      await Future.delayed(interval);
      yield DateTime.now();
    }
  }
}
