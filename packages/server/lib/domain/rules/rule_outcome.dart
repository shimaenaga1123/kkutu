sealed class RuleOutcome {
  const RuleOutcome();
}

final class Accepted extends RuleOutcome {
  const Accepted();
}

sealed class Rejected extends RuleOutcome {
  const Rejected();
}

final class TooShort extends Rejected {
  const TooShort();
}

final class NotKorean extends Rejected {
  const NotKorean();
}

final class Duplicate extends Rejected {
  const Duplicate();
}

final class ChainMismatch extends Rejected {
  final Set<String> expected;
  final String got;

  const ChainMismatch({required this.expected, required this.got});
}

final class NotInDictionary extends Rejected {
  const NotInDictionary();
}
