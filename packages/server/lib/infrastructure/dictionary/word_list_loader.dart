import 'dart:convert';
import 'dart:io';

abstract interface class WordSource {
  Stream<String> lines();
}

final class FileSource implements WordSource {
  final String path;
  const FileSource(this.path);

  @override
  Stream<String> lines() => File(
    path,
  ).openRead().transform(utf8.decoder).transform(const LineSplitter());
}

final class MultiSource implements WordSource {
  final List<WordSource> sources;
  const MultiSource(this.sources);

  @override
  Stream<String> lines() async* {
    for (final source in sources) {
      yield* source.lines();
    }
  }
}

final class StringSource implements WordSource {
  final String content;
  const StringSource(this.content);

  @override
  Stream<String> lines() =>
      Stream.fromIterable(const LineSplitter().convert(content));
}

final class WordListLoader {
  const WordListLoader();

  Stream<String> load(
    WordSource source, {
    void Function(int linesProcessed)? onProgress,
  }) async* {
    var count = 0;
    await for (final line in source.lines()) {
      onProgress?.call(++count);
      yield line;
    }
  }
}
