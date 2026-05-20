import 'rule.dart';
import 'rule_outcome.dart';

final Rule duplicatedRule = (RuleContext ctx) {
  final valid = !ctx.state.usedWords.contains(ctx.normalized);
  return valid ? const Accepted() : const Duplicate();
};
