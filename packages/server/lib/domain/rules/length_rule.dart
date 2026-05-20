import 'rule.dart';
import 'rule_outcome.dart';

final Rule lengthRule = (RuleContext ctx) {
  final valid = ctx.normalized.runes.length >= ctx.settings.minWordLength;
  return valid ? const Accepted() : const TooShort();
};
