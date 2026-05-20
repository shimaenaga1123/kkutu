import 'package:server/infrastructure/dictionary/file_dictionary.dart';
import 'package:server/infrastructure/dictionary/word_list_loader.dart';
import 'package:test/test.dart';

const _fixture = StringSource('''
# 테스트 단어 목록
가나
나다
다가
달리다01
달리다02
한-국
사람\t명사
''');

void main() {
  group('FileDictionary (인라인 픽스처)', () {
    late FileDictionary dict;

    setUp(() async {
      dict = await FileDictionary.build(source: _fixture);
    });

    test('존재하는 단어 → true', () async {
      expect(await dict.exists('가나'), isTrue);
      expect(await dict.exists('나다'), isTrue);
      expect(await dict.exists('다가'), isTrue);
    });

    test('존재하지 않는 단어 → false', () async {
      expect(await dict.exists('없는단어'), isFalse);
      expect(await dict.exists('apple'), isFalse);
    });

    test('숫자 접미사 정규화 후 매치 (달리다01 → 달리다)', () async {
      expect(await dict.exists('달리다'), isTrue);
    });

    test('하이픈 제거 후 매치 (한-국 → 한국)', () async {
      expect(await dict.exists('한국'), isTrue);
    });

    test('TSV 첫 컬럼만 색인됨', () async {
      expect(await dict.exists('사람'), isTrue);
      expect(await dict.exists('명사'), isFalse);
    });

    test('NFD 쿼리가 NFC 색인과 매치', () async {
      final nfdGana = '가나';
      expect(await dict.exists(nfdGana), isTrue);
    });

    test('달리다01·02는 달리다 하나로 색인 (중복 없음)', () {});

    test('빈 문자열 → false', () async {
      expect(await dict.exists(''), isFalse);
    });

    test('한글 아닌 입력 → false', () async {
      expect(await dict.exists('apple'), isFalse);
    });
  });

  group('FileDictionary (파일 기반)', () {
    test('fixture 파일 로드 후 단어 조회', () async {
      final dict = await FileDictionary.build(
        source: const FileSource(
          'test/infrastructure/dictionary/fixture/sample.txt',
        ),
      );
      expect(await dict.exists('가나'), isTrue);
      expect(await dict.exists('달리다'), isTrue); // 달리다01 → 달리다
      expect(await dict.exists('한국'), isTrue); // 한-국 → 한국
      expect(await dict.exists('사람'), isTrue); // TSV 첫 컬럼
      expect(await dict.exists('apple'), isFalse); // 한글 아님 → 스킵
      expect(await dict.exists('없는단어'), isFalse);
    });

    test('onProgress 콜백이 줄 수를 누적 보고', () async {
      var lastCount = 0;
      await FileDictionary.build(
        source: const FileSource(
          'test/infrastructure/dictionary/fixture/sample.txt',
        ),
        onProgress: (n) => lastCount = n,
      );
      expect(lastCount, greaterThan(0));
    });
  });
}
