import '../../domain/events/game_event.dart';
import '../../domain/models/game_state.dart';
import '../../domain/models/word.dart';
import '../../domain/rules/rule.dart';
import '../../domain/rules/rule_outcome.dart';
import '../engine_context.dart';

class SubmitWordHandler {
  final EngineContext _ctx;

  SubmitWordHandler(this._ctx);

  Future<void> handle(String playerId, String rawWord) async {
    final state = _ctx.state;
    if (state.phase != GamePhase.inTurn) return;

    final turn = state.currentTurn;
    if (turn == null || turn.playerId != playerId) return;

    final word = Word.fromInput(rawWord);
    _ctx.eventPublisher.publish(
      WordSubmitted(playerId: playerId, word: word.text),
    );

    final ruleContext = RuleContext(
      word: word.text,
      normalized: word.normalized,
      state: state,
      settings: _ctx.settings,
    );

    final token = _ctx.beginSubmission();
    final outcome = await _ctx.validator.validate(ruleContext);

    if (!_ctx.isSubmissionAlive(token)) return;
    if (_ctx.state.phase != GamePhase.inTurn) return;
    if (_ctx.state.currentTurn?.turnNumber != turn.turnNumber) return;

    if (outcome is Rejected) {
      _ctx.eventPublisher.publish(
        WordRejected(
          playerId: playerId,
          word: word.text,
          reason: _toReason(outcome),
        ),
      );
      return;
    }

    _ctx.timeoutScheduler.cancel();

    final afterWord = _ctx.state.copyWith(
      usedWords: {..._ctx.state.usedWords, word.normalized},
      wordHistory: [..._ctx.state.wordHistory, word],
    );

    final nextTurn = _ctx.turnManager.createNextTurn(afterWord, word);

    final next = afterWord.copyWith(
      currentTurn: nextTurn,
      roundNumber: nextTurn.turnNumber,
    );
    _ctx.setState(next);

    _ctx.eventPublisher.publish(
      WordAccepted(
        playerId: playerId,
        word: word.text,
        nextRequiredChars: nextTurn.requiredFirstChars,
      ),
    );
    _ctx.eventPublisher.publish(TurnStarted(turn: nextTurn));
    _ctx.timeoutScheduler.arm(nextTurn);
  }

  RejectionReason _toReason(Rejected r) => switch (r) {
    TooShort() => RejectionReason.tooShort,
    NotKorean() => RejectionReason.notKorean,
    Duplicate() => RejectionReason.duplicate,
    ChainMismatch() => RejectionReason.chainMismatch,
    NotInDictionary() => RejectionReason.notInDictionary,
  };
}
