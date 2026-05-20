abstract interface class WordIndex {
  bool contains(String word);
  int get size;

  static Future<WordIndex> buildFrom(Stream<String> words) =>
      HashSetIndex._buildFrom(words);
}

final class HashSetIndex implements WordIndex {
  final Set<String> _set;

  HashSetIndex._(this._set);

  static Future<HashSetIndex> _buildFrom(Stream<String> words) async {
    final set = <String>{};
    await for (final word in words) {
      set.add(word);
    }
    return HashSetIndex._(set);
  }

  @override
  bool contains(String word) => _set.contains(word);

  @override
  int get size => _set.length;
}
