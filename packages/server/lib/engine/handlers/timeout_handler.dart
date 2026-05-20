import '../../domain/events/game_event.dart';
import '../../domain/models/game_result.dart';
import '../../domain/models/game_state.dart';
import '../engine_context.dart';

class TimeoutHandler {
  final EngineContext _ctx;

  TimeoutHandler(this._ctx);

  Future<void> handle() async {
    final state = _ctx.state;
    if (state.phase != GamePhase.inTurn) return;
    final turn = state.currentTurn;
    if (turn == null) return;

    _ctx.invalidateSubmissions();
    _ctx.eventPublisher.publish(TurnTimedOut(playerId: turn.playerId));

    var next = state;
    if (_ctx.settings.eliminationOnTimeout) {
      final idx = state.players.indexWhere((p) => p.id == turn.playerId);
      final updated = [...state.players];
      updated[idx] = updated[idx].copyWith(isAlive: false);
      next = state.copyWith(players: updated);

      _ctx.eventPublisher.publish(
        PlayerEliminated(
          playerId: turn.playerId,
          reason: EliminationReason.timeout,
        ),
      );
    }

    final alive = next.alivePlayers;

    if (alive.length <= 1) {
      next = next.copyWith(phase: GamePhase.finished, currentTurn: null);
      _ctx.setState(next);
      _ctx.eventPublisher.publish(
        GameOver(
          result: GameResult.lastSurvivor(
            winnerId: alive.first.id,
            winnerNickname: alive.first.nickname,
            finalScores: {for (final p in next.players) p.id: p.score},
          ),
        ),
      );
      return;
    }

    final nextTurn = _ctx.turnManager.advanceTurn(next);
    next = next.copyWith(currentTurn: nextTurn);
    _ctx.setState(next);

    _ctx.eventPublisher.publish(TurnStarted(turn: nextTurn));
    _ctx.timeoutScheduler.arm(nextTurn);
  }
}
