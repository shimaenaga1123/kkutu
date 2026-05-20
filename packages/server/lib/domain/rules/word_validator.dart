import '../ports/dictionary_port.dart';
import 'rule.dart';
import 'rule_outcome.dart';
import 'korean_only_rule.dart';
import 'length_rule.dart';
import 'duplicated_rule.dart';
import 'chain_rule.dart';

class WordValidator {
  final DictionaryPort _dictionary;

  const WordValidator({required DictionaryPort dictionary})
    : _dictionary = dictionary;

  static final _syncRules = <Rule>[
    koreanOnlyRule,
    lengthRule,
    duplicatedRule,
    chainRule,
  ];

  Future<RuleOutcome> validate(RuleContext context) async {
    for (final rule in _syncRules) {
      final outcome = rule(context);
      if (outcome is Rejected) return outcome;
    }

    final exists = await _dictionary.exists(context.word);
    return exists ? const Accepted() : const NotInDictionary();
  }
}
