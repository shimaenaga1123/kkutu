abstract interface class ClockPort {
  DateTime now();
  Future<void> sleep(Duration duration);
  Stream<DateTime> ticks(Duration interval);
}
