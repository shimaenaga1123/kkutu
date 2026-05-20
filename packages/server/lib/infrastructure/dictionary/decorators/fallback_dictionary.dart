import '../../../domain/ports/dictionary_port.dart';

final class FallbackDictionary implements DictionaryPort {
  final DictionaryPort _primary;
  final DictionaryPort _secondary;

  const FallbackDictionary(this._primary, this._secondary);

  @override
  Future<bool> exists(String word) async {
    try {
      return await _primary.exists(word);
    } catch (_) {
      return _secondary.exists(word);
    }
  }
}
