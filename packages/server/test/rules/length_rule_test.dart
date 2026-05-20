import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/game_state.dart';
import 'package:server/domain/rules/length_rule.dart';
import 'package:server/domain/rules/rule.dart';
import 'package:server/domain/rules/rule_outcome.dart';
import 'package:test/test.dart';

RuleContext _ctx(String normalized, {int minLen = 2}) => RuleContext(
  word: normalized,
  normalized: normalized,
  state: GameState.initial(),
  settings: GameSettings(minWordLength: minLen),
);

void main() {
  group('lengthRule', () {
    test('1음절, minWordLength=2 → TooShort', () {
      expect(lengthRule(_ctx('가')), isA<TooShort>());
    });

    test('2음절, minWordLength=2 → Accepted', () {
      expect(lengthRule(_ctx('가나')), isA<Accepted>());
    });

    test('3음절, minWordLength=2 → Accepted', () {
      expect(lengthRule(_ctx('가나다')), isA<Accepted>());
    });

    test('2음절, minWordLength=3 → TooShort', () {
      expect(lengthRule(_ctx('가나', minLen: 3)), isA<TooShort>());
    });

    test('3음절, minWordLength=3 → Accepted', () {
      expect(lengthRule(_ctx('가나다', minLen: 3)), isA<Accepted>());
    });
  });
}
