import '../../../domain/ports/dictionary_port.dart';

final class LoggingDictionary implements DictionaryPort {
  final DictionaryPort _inner;
  final void Function(String) _log;

  LoggingDictionary(this._inner, {void Function(String)? log})
    : _log = log ?? print;

  @override
  Future<bool> exists(String word) async {
    final sw = Stopwatch()..start();
    try {
      final result = await _inner.exists(word);
      sw.stop();
      _log('[dict] exists("$word") = $result (${sw.elapsedMicroseconds}µs)');
      return result;
    } catch (e) {
      sw.stop();
      _log('[dict] exists("$word") threw: $e (${sw.elapsedMicroseconds}µs)');
      rethrow;
    }
  }
}
