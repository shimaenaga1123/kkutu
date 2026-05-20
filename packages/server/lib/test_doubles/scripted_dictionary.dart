import 'dart:collection';

import '../domain/ports/clock_port.dart';
import '../domain/ports/dictionary_port.dart';

class ScriptedDictionary implements DictionaryPort {
  ScriptedDictionary({
    required ClockPort clock,
    bool defaultExists = false,
    Duration defaultDelay = Duration.zero,
  }) : _clock = clock,
       _defaultExists = defaultExists,
       _defaultDelay = defaultDelay;

  final ClockPort _clock;
  final bool _defaultExists;
  final Duration _defaultDelay;
  final Map<String, Queue<_Response>> _scripts = {};
  final List<String> _calls = [];

  void respond(
    String word, {
    bool exists = true,
    Duration delay = Duration.zero,
    Object? error,
  }) {
    _scripts
        .putIfAbsent(word, () => Queue<_Response>())
        .add(_Response(exists: exists, delay: delay, error: error));
  }

  void respondSequence(String word, List<_Response> responses) {
    _scripts.putIfAbsent(word, () => Queue<_Response>()).addAll(responses);
  }

  void clearScript(String word) {
    _scripts.remove(word);
  }

  void clearAll() {
    _scripts.clear();
    _calls.clear();
  }

  List<String> get calls => List.unmodifiable(_calls);

  int get callCount => _calls.length;

  @override
  Future<bool> exists(String word) async {
    _calls.add(word);
    final queue = _scripts[word];
    final response = (queue != null && queue.isNotEmpty)
        ? queue.removeFirst()
        : _Response(exists: _defaultExists, delay: _defaultDelay);

    if (response.delay > Duration.zero) {
      await _clock.sleep(response.delay);
    }
    if (response.error != null) {
      throw response.error!;
    }
    return response.exists;
  }
}

class _Response {
  const _Response({required this.exists, required this.delay, this.error});

  final bool exists;
  final Duration delay;
  final Object? error;
}
