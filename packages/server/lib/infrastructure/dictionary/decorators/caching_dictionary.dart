import 'dart:collection';

import '../../../domain/ports/dictionary_port.dart';

final class CachingDictionary implements DictionaryPort {
  final DictionaryPort _inner;
  final int maxSize;

  final _cache = LinkedHashMap<String, bool>();

  CachingDictionary(this._inner, {this.maxSize = 1000});

  int get cacheSize => _cache.length;

  void invalidate(String word) => _cache.remove(word);
  void clear() => _cache.clear();

  @override
  Future<bool> exists(String word) async {
    final cached = _cache[word];
    if (cached != null) {
      _cache
        ..remove(word)
        ..[word] = cached;
      return cached;
    }

    final result = await _inner.exists(word);

    if (_cache.length >= maxSize) {
      _cache.remove(_cache.keys.first);
    }
    _cache[word] = result;

    return result;
  }
}
