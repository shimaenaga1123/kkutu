import 'rule_outcome.dart';
import '../models/game_state.dart';
import '../models/game_settings.dart';

typedef Rule = RuleOutcome Function(RuleContext ctx);

class RuleContext {
  final String word;
  final String normalized;
  final GameState state;
  final GameSettings settings;

  const RuleContext({
    required this.word,
    required this.normalized,
    required this.state,
    required this.settings,
  });
}
