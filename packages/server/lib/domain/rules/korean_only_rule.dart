import 'rule.dart';
import 'rule_outcome.dart';

final Rule koreanOnlyRule = (RuleContext ctx) {
  final valid = RegExp(r'^[가-힣]+$').hasMatch(ctx.normalized);
  return valid ? const Accepted() : const NotKorean();
};
