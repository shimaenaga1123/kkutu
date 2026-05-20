import '../../domain/ports/dictionary_port.dart';
import 'word_index.dart';
import 'word_list_loader.dart';
import 'word_normalizer.dart';

final class FileDictionary implements DictionaryPort {
  final WordNormalizer _normalizer;
  final WordIndex _index;

  FileDictionary._({
    required WordNormalizer normalizer,
    required WordIndex index,
  }) : _normalizer = normalizer,
       _index = index;

  static Future<FileDictionary> build({
    required WordSource source,
    WordNormalizer normalizer = const WordNormalizer(),
    WordListLoader loader = const WordListLoader(),
    void Function(int linesProcessed)? onProgress,
  }) async {
    final wordStream = loader
        .load(source, onProgress: onProgress)
        .map(normalizer.normalize)
        .where((s) => s != null)
        .cast<String>();

    final index = await WordIndex.buildFrom(wordStream);
    return FileDictionary._(normalizer: normalizer, index: index);
  }

  @override
  Future<bool> exists(String word) async {
    try {
      final normalized = _normalizer.normalize(word);
      if (normalized == null) return false;
      return _index.contains(normalized);
    } catch (_) {
      return false;
    }
  }

  int get size => _index.size;
}
