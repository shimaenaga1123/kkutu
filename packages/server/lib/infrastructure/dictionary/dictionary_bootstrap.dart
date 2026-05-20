import 'dart:io';

import 'file_dictionary.dart';
import 'word_list_loader.dart';
import 'word_normalizer.dart';

final class DictionaryBootstrap {
  static Future<FileDictionary> load({
    required List<String> wordlistPaths,
    WordNormalizer normalizer = const WordNormalizer(),
    void Function(String message)? log,
    int minWords = 0,
  }) async {
    if (wordlistPaths.isEmpty) {
      throw ArgumentError('wordlistPaths must not be empty');
    }

    for (final path in wordlistPaths) {
      if (!File(path).existsSync()) {
        throw FileSystemException('Wordlist not found', path);
      }
    }

    final sources = wordlistPaths.map(FileSource.new).toList();
    final WordSource source = sources.length == 1
        ? sources.first
        : MultiSource(sources);

    log?.call('[boot] loading wordlist...');

    final sw = Stopwatch()..start();
    var linesProcessed = 0;

    final dict = await FileDictionary.build(
      source: source,
      normalizer: normalizer,
      onProgress: (n) => linesProcessed = n,
    );

    sw.stop();
    log?.call(
      '[boot] dictionary ready: ${dict.size} words '
      '($linesProcessed lines, ${sw.elapsedMilliseconds}ms)',
    );

    if (dict.size < minWords) {
      throw StateError(
        'Dictionary too small: ${dict.size} words (minimum: $minWords)',
      );
    }

    return dict;
  }
}
