import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/game_state.dart';
import 'package:server/domain/models/word.dart';
import 'package:server/domain/rules/chain_rule.dart';
import 'package:server/domain/rules/rule.dart';
import 'package:server/domain/rules/rule_outcome.dart';
import 'package:test/test.dart';

RuleContext _ctx(
  String normalized,
  List<Word> history, {
  bool allowDuim = true,
}) => RuleContext(
  word: normalized,
  normalized: normalized,
  state: GameState.initial().copyWith(wordHistory: history),
  settings: GameSettings(allowDuim: allowDuim),
);

void main() {
  group('chainRule', () {
    test('첫 턴(wordHistory 비어 있음) → 체인 제약 없음 → Accepted', () {
      expect(chainRule(_ctx('아무말', [])), isA<Accepted>());
    });

    test('이전 단어 끝 "나", 제출 단어 시작 "나" → Accepted', () {
      final history = [Word.fromInput('가나')]; // lastChar = '나'
      expect(chainRule(_ctx('나다', history)), isA<Accepted>());
    });

    test('이전 단어 끝 "나", 제출 단어 시작 "다" → ChainMismatch', () {
      final history = [Word.fromInput('가나')];
      final result = chainRule(_ctx('다라', history));
      expect(result, isA<ChainMismatch>());
      expect((result as ChainMismatch).got, '다');
      expect(result.expected, {'나'});
    });

    test('allowDuim=true: 이전 끝 "리", 제출 시작 "이" → Accepted (ㄹ→ㅇ 두음)', () {
      final history = [Word.fromInput('가리')]; // lastChar = '리'
      expect(chainRule(_ctx('이야기', history)), isA<Accepted>());
    });

    test('allowDuim=true: 이전 끝 "라", 제출 시작 "나" → Accepted (ㄹ→ㄴ 두음)', () {
      final history = [Word.fromInput('우라')]; // lastChar = '라'
      expect(chainRule(_ctx('나라', history)), isA<Accepted>());
    });

    test('allowDuim=true: 이전 끝 "녀", 제출 시작 "여" → Accepted (ㄴ→ㅇ 두음)', () {
      final history = [Word.fromInput('소녀')]; // lastChar = '녀'
      expect(chainRule(_ctx('여자', history)), isA<Accepted>());
    });

    test('allowDuim=false: 이전 끝 "리", 제출 시작 "이" → ChainMismatch', () {
      final history = [Word.fromInput('가리')];
      final result = chainRule(_ctx('이야기', history, allowDuim: false));
      expect(result, isA<ChainMismatch>());
      expect((result as ChainMismatch).expected, {'리'});
    });

    test('allowDuim=false: 이전 끝 "리", 제출 시작 "리" → Accepted', () {
      final history = [Word.fromInput('가리')];
      expect(chainRule(_ctx('리듬', history, allowDuim: false)), isA<Accepted>());
    });

    test('이전 끝이 받침 있는 음절 "밥", 제출 시작 "밥" → Accepted', () {
      final history = [Word.fromInput('보리밥')]; // lastChar = '밥'
      expect(chainRule(_ctx('밥통', history)), isA<Accepted>());
    });

    test('이전 끝이 받침 있는 음절 "밥", 제출 시작 "보" → ChainMismatch', () {
      final history = [Word.fromInput('보리밥')];
      final result = chainRule(_ctx('보름', history));
      expect(result, isA<ChainMismatch>());
      expect((result as ChainMismatch).got, '보');
    });

    test('ChainMismatch는 expected와 got을 정확히 담는다', () {
      final history = [Word.fromInput('가나')]; // lastChar = '나'
      final result = chainRule(_ctx('마바', history)) as ChainMismatch;
      expect(result.expected, {'나'});
      expect(result.got, '마');
    });
  });
}
