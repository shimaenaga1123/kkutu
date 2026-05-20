import 'package:fixnum/fixnum.dart' as fixnum;
import 'package:shared/generated/game.pb.dart' as pb;

import '../../domain/events/game_event.dart';
import '../../domain/models/game_result.dart';
import '../../domain/models/player.dart';
import '../../domain/models/turn.dart';

class EventToProto {
  pb.ServerEvent? convert(
    GameEvent event, {
    required int eventId,
    required String roomId,
    required int emittedAt,
    required List<Player> players,
    Turn? currentTurn,
  }) {
    final payload = _toPayload(
      event,
      players: players,
      currentTurn: currentTurn,
    );
    if (payload == null) return null;

    return payload
      ..eventId = fixnum.Int64(eventId)
      ..roomId = roomId
      ..emittedAt = fixnum.Int64(emittedAt);
  }

  pb.ServerEvent? _toPayload(
    GameEvent event, {
    required List<Player> players,
    Turn? currentTurn,
  }) {
    return switch (event) {
      GameCreated() => null,
      PlayerReady() => null,
      WordSubmitted() => null,
      GameStarted(:final firstTurn) => pb.ServerEvent(
        gameStarted: pb.GameStarted(
          firstTurn: turnToProto(firstTurn),
          playerOrder: players.map((p) => p.id),
        ),
      ),
      TurnStarted(:final turn) => pb.ServerEvent(
        turnStarted: pb.TurnStarted(turn: turnToProto(turn)),
      ),
      WordAccepted(:final playerId, :final word, :final nextRequiredChars) =>
        pb.ServerEvent(
          wordAccepted: pb.WordAccepted(
            playerId: playerId,
            word: word,
            nextRequiredChars: nextRequiredChars.toList(),
            newScore:
                players.where((p) => p.id == playerId).firstOrNull?.score ?? 0,
          ),
        ),
      WordRejected(:final playerId, :final word, :final reason) =>
        pb.ServerEvent(
          wordRejected: pb.WordRejected(
            playerId: playerId,
            word: word,
            reason: _rejectionReasonToProto(reason),
            expectedChars: currentTurn?.requiredFirstChars.toList() ?? [],
          ),
        ),
      TurnTimedOut(:final playerId) => pb.ServerEvent(
        turnTimedOut: pb.TurnTimedOut(
          playerId: playerId,
          turnNumber: currentTurn?.turnNumber ?? 0,
        ),
      ),
      PlayerEliminated(:final playerId, :final reason) => pb.ServerEvent(
        playerEliminated: pb.PlayerEliminated(
          playerId: playerId,
          reason: _eliminationReasonToProto(reason),
        ),
      ),
      GameOver(:final result) => pb.ServerEvent(
        gameOver: _gameResultToProto(result, players),
      ),
    };
  }

  pb.Turn turnToProto(Turn t) => pb.Turn(
    turnNumber: t.turnNumber,
    playerId: t.playerId,
    requiredFirstChars: t.requiredFirstChars.toList(),
    startedAt: fixnum.Int64(t.startedAt.millisecondsSinceEpoch),
    deadline: fixnum.Int64(t.deadline.millisecondsSinceEpoch),
    timeLimitMs: t.timeLimit * 1000,
  );

  pb.Player playerToProto(Player p) => pb.Player(
    playerId: p.id,
    nickname: p.nickname,
    score: p.score,
    isAlive: p.isAlive,
    isReady: p.isReady,
    consecutiveFailures: p.consecutiveFailures,
  );

  pb.WordRejectReason _rejectionReasonToProto(RejectionReason reason) =>
      switch (reason) {
        RejectionReason.tooShort =>
          pb.WordRejectReason.WORD_REJECT_REASON_TOO_SHORT,
        RejectionReason.notKorean =>
          pb.WordRejectReason.WORD_REJECT_REASON_NOT_KOREAN,
        RejectionReason.duplicate =>
          pb.WordRejectReason.WORD_REJECT_REASON_DUPLICATE,
        RejectionReason.chainMismatch =>
          pb.WordRejectReason.WORD_REJECT_REASON_CHAIN_MISMATCH,
        RejectionReason.notInDictionary =>
          pb.WordRejectReason.WORD_REJECT_REASON_NOT_IN_DICTIONARY,
      };

  pb.EliminationReason _eliminationReasonToProto(EliminationReason reason) =>
      switch (reason) {
        EliminationReason.timeout =>
          pb.EliminationReason.ELIMINATION_REASON_TIMEOUT,
        EliminationReason.consecutiveFailures =>
          pb.EliminationReason.ELIMINATION_REASON_CONSECUTIVE_FAILURES,
        EliminationReason.left =>
          pb.EliminationReason.ELIMINATION_REASON_FORFEIT,
      };

  pb.GameOver _gameResultToProto(GameResult result, List<Player> players) {
    final (reason, winnerId) = switch (result) {
      LastSurvivor(:final winnerId) => (
        pb.GameOverReason.GAME_OVER_REASON_LAST_SURVIVOR,
        winnerId,
      ),
      Surrender(:final winnerId) => (
        pb.GameOverReason.GAME_OVER_REASON_ALL_FORFEITED,
        winnerId,
      ),
      NoMoreWords(:final winnerId) => (
        pb.GameOverReason.GAME_OVER_REASON_LAST_SURVIVOR,
        winnerId,
      ),
    };

    final finalScores = result.finalScores;

    return pb.GameOver(
      winnerPlayerId: winnerId,
      reason: reason,
      finalScores: players.map(
        (p) => pb.PlayerScore(
          playerId: p.id,
          score: finalScores[p.id] ?? p.score,
          isWinner: p.id == winnerId,
        ),
      ),
    );
  }
}
