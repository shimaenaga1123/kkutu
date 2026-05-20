import 'dart:io';

import 'package:server/infrastructure/dictionary/word_list_loader.dart';
import 'package:test/test.dart';

void main() {
  group('StringSource', () {
    test('줄 단위로 스트림 반환', () async {
      const source = StringSource('가\n나\n다');
      expect(await source.lines().toList(), ['가', '나', '다']);
    });

    test('CRLF 줄 끝 처리', () async {
      const source = StringSource('가\r\n나\r\n다');
      expect(await source.lines().toList(), ['가', '나', '다']);
    });

    test('빈 문자열 → 빈 리스트', () async {
      const source = StringSource('');
      expect(await source.lines().toList(), isEmpty);
    });
  });

  group('MultiSource', () {
    test('여러 소스를 순서대로 합성', () async {
      const source = MultiSource([StringSource('가\n나'), StringSource('다\n라')]);
      expect(await source.lines().toList(), ['가', '나', '다', '라']);
    });

    test('첫 소스가 비어도 두 번째 소스는 정상 반환', () async {
      const source = MultiSource([StringSource(''), StringSource('가')]);
      expect(await source.lines().toList(), ['가']);
    });
  });

  group('WordListLoader', () {
    const loader = WordListLoader();

    test('진행 콜백 호출 횟수 = 줄 수', () async {
      const source = StringSource('가\n나\n다');
      final counts = <int>[];
      await loader.load(source, onProgress: counts.add).toList();
      expect(counts, [1, 2, 3]);
    });

    test('콜백 없이도 정상 동작', () async {
      const source = StringSource('가\n나');
      expect(await loader.load(source).toList(), ['가', '나']);
    });
  });

  group('FileSource', () {
    test('실제 파일 로드', () async {
      const source = FileSource(
        'test/infrastructure/dictionary/fixture/sample.txt',
      );
      final lines = await source.lines().toList();
      expect(lines, contains('가나'));
      expect(lines, contains('사과'));
    });

    test('존재하지 않는 파일은 스트림 오류', () async {
      const source = FileSource('/nonexistent/path/file.txt');
      await expectLater(
        source.lines().toList(),
        throwsA(isA<FileSystemException>()),
      );
    });
  });
}
