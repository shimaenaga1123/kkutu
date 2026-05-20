import '../../../domain/ports/dictionary_port.dart';

final class MetricsDictionary implements DictionaryPort {
  final DictionaryPort _inner;

  int _hits = 0;
  int _misses = 0;
  int _errors = 0;
  int _totalLatencyMicros = 0;

  MetricsDictionary(this._inner);

  int get hits => _hits;
  int get misses => _misses;
  int get errors => _errors;
  int get total => _hits + _misses;
  double get hitRate => total == 0 ? 0.0 : _hits / total;
  int get avgLatencyMicros => total == 0 ? 0 : _totalLatencyMicros ~/ total;

  void reset() {
    _hits = 0;
    _misses = 0;
    _errors = 0;
    _totalLatencyMicros = 0;
  }

  @override
  Future<bool> exists(String word) async {
    final sw = Stopwatch()..start();
    try {
      final result = await _inner.exists(word);
      sw.stop();
      _totalLatencyMicros += sw.elapsedMicroseconds;
      result ? _hits++ : _misses++;
      return result;
    } catch (e) {
      sw.stop();
      _errors++;
      rethrow;
    }
  }
}
