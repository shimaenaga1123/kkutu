import 'package:server/infrastructure/dictionary/word_normalizer.dart';
import 'package:test/test.dart';

void main() {
  const n = WordNormalizer();

  group('기본 처리', () {
    test('일반 한글 단어는 그대로', () {
      expect(n.normalize('사과'), '사과');
      expect(n.normalize('대한민국'), '대한민국');
    });

    test('앞뒤 공백 제거', () {
      expect(n.normalize('  사과  '), '사과');
      expect(n.normalize('\t나라\t'), '나라');
    });

    test('빈 줄 → null', () {
      expect(n.normalize(''), isNull);
      expect(n.normalize('   '), isNull);
    });

    test('주석 줄 → null', () {
      expect(n.normalize('# 이것은 주석'), isNull);
      expect(n.normalize('#사과'), isNull);
    });
  });

  group('BOM 처리', () {
    test('BOM 제거 후 정규화', () {
      expect(n.normalize('﻿사과'), '사과');
    });
  });

  group('TSV 처리', () {
    test('탭 이후 내용 무시', () {
      expect(n.normalize('사과\t명사\t쉬움'), '사과');
      expect(n.normalize('달리다\t동사'), '달리다');
    });

    test('탭 이전에 공백 있으면 제거', () {
      expect(n.normalize('사과 \t명사'), '사과');
    });
  });

  group('숫자 접미사', () {
    test('끝 숫자 제거', () {
      expect(n.normalize('달리다01'), '달리다');
      expect(n.normalize('달리다99'), '달리다');
      expect(n.normalize('사과1'), '사과');
    });

    test('숫자만 있으면 제거 후 빈 문자열 → null', () {
      expect(n.normalize('123'), isNull);
    });
  });

  group('하이픈 처리', () {
    test('단일 하이픈 제거', () {
      expect(n.normalize('한-국'), '한국');
    });

    test('복수 하이픈 제거', () {
      expect(n.normalize('대-한-민-국'), '대한민국');
    });
  });

  group('한글 외 문자 필터링', () {
    test('영문 → null', () {
      expect(n.normalize('apple'), isNull);
      expect(n.normalize('한글English'), isNull);
    });

    test('한자 → null', () {
      expect(n.normalize('漢字'), isNull);
      expect(n.normalize('한漢'), isNull);
    });

    test('공백 포함(trim 후에도 내부 공백) → null', () {
      expect(n.normalize('사과 나무'), isNull);
    });

    test('특수문자 → null', () {
      expect(n.normalize('사과!'), isNull);
    });
  });

  group('NFD → NFC 변환', () {
    test('초성+중성 → 완성 음절', () {
      // '가' NFD: U+1100(ㄱ) U+1161(ㅏ)
      expect(n.normalize('가'), '가');
    });

    test('초성+중성+종성 → 완성 음절', () {
      // '각' NFD: U+1100 U+1161 U+11A8(ㄱ 종성)
      expect(n.normalize('각'), '각');
    });

    test('여러 글자 NFD 합성', () {
      // '가나' NFD
      expect(n.normalize('가나'), '가나');
    });

    test('NFC 입력은 그대로 통과', () {
      expect(n.normalize('가나다'), '가나다');
    });

    test('NFD 단어가 사전의 NFC 항목과 동일해야 함', () {
      // 빌드 시 NFC, 쿼리 시 NFD → 같은 결과
      final nfcResult = n.normalize('나다');
      final nfdResult = n.normalize('나다');
      expect(nfcResult, nfdResult);
    });
  });
}
