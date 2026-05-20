import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/game_state.dart';
import 'package:server/domain/rules/korean_only_rule.dart';
import 'package:server/domain/rules/rule.dart';
import 'package:server/domain/rules/rule_outcome.dart';
import 'package:test/test.dart';

RuleContext _ctx(String normalized) => RuleContext(
  word: normalized,
  normalized: normalized,
  state: GameState.initial(),
  settings: const GameSettings(),
);

void main() {
  group('koreanOnlyRule', () {
    test('순한국어 단어 → Accepted', () {
      expect(koreanOnlyRule(_ctx('한국어')), isA<Accepted>());
    });

    test('단일 음절 → Accepted', () {
      expect(koreanOnlyRule(_ctx('가')), isA<Accepted>());
    });

    test('라틴 문자 → NotKorean', () {
      expect(koreanOnlyRule(_ctx('hello')), isA<NotKorean>());
    });

    test('한글 + 숫자 혼합 → NotKorean', () {
      expect(koreanOnlyRule(_ctx('한글123')), isA<NotKorean>());
    });

    test('빈 문자열 → NotKorean', () {
      expect(koreanOnlyRule(_ctx('')), isA<NotKorean>());
    });

    test('공백 포함 → NotKorean', () {
      expect(koreanOnlyRule(_ctx('한 글')), isA<NotKorean>());
    });
  });
}
