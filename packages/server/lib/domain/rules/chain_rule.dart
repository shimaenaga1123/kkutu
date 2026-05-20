import 'rule.dart';
import 'rule_outcome.dart';
import 'package:characters/characters.dart';
import './duim/duim_mapper.dart';

final Rule chainRule = (RuleContext ctx) {
  if (ctx.state.wordHistory.isEmpty) return const Accepted();
  final expected = duimEquivalents(
    ctx.state.wordHistory.last.lastChar,
    allowDuim: ctx.settings.allowDuim,
  );
  final got = ctx.normalized.characters.first;
  final valid = expected.contains(got);
  return valid ? const Accepted() : ChainMismatch(expected: expected, got: got);
};
