import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/game_state.dart';
import 'package:server/domain/rules/duplicated_rule.dart';
import 'package:server/domain/rules/rule.dart';
import 'package:server/domain/rules/rule_outcome.dart';
import 'package:test/test.dart';

RuleContext _ctx(String normalized, Set<String> usedWords) => RuleContext(
  word: normalized,
  normalized: normalized,
  state: GameState.initial().copyWith(usedWords: usedWords),
  settings: const GameSettings(),
);

void main() {
  group('duplicatedRule', () {
    test('usedWords가 비어 있으면 → Accepted', () {
      expect(duplicatedRule(_ctx('가나', {})), isA<Accepted>());
    });

    test('usedWords에 없는 단어 → Accepted', () {
      expect(duplicatedRule(_ctx('새단어', {'가나', '나다'})), isA<Accepted>());
    });

    test('usedWords에 이미 있는 단어 → Duplicate', () {
      expect(duplicatedRule(_ctx('가나', {'가나', '나다'})), isA<Duplicate>());
    });

    test('normalized 기준으로 비교 (공백 제거 후 동일) → Duplicate', () {
      expect(duplicatedRule(_ctx('가나', {'가나'})), isA<Duplicate>());
    });
  });
}
