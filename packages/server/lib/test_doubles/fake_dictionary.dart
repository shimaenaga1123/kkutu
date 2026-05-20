import '../domain/ports/dictionary_port.dart';

class FakeDictionary implements DictionaryPort {
  FakeDictionary([Iterable<String>? words])
    : _known = (words ?? const <String>[]).toSet();

  factory FakeDictionary.empty() => FakeDictionary();

  factory FakeDictionary.of(Iterable<String> words) => FakeDictionary(words);

  final Set<String> _known;
  final List<String> _calls = [];

  void add(String word) {
    _known.add(word);
  }

  void addAll(Iterable<String> words) {
    _known.addAll(words);
  }

  void remove(String word) {
    _known.remove(word);
  }

  void clear() {
    _known.clear();
  }

  List<String> get calls => List.unmodifiable(_calls);

  int get callCount => _calls.length;

  bool wasQueried(String word) => _calls.contains(word);

  void resetCalls() {
    _calls.clear();
  }

  @override
  Future<bool> exists(String word) async {
    _calls.add(word);
    return _known.contains(word);
  }
}
