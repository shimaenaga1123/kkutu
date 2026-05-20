import '../../domain/events/game_event.dart';
import '../../domain/models/game_result.dart';
import '../../domain/models/game_state.dart';
import '../engine_context.dart';

class LeaveHandler {
  final EngineContext _ctx;

  LeaveHandler(this._ctx);

  Future<void> handle(String playerId) async {
    final state = _ctx.state;
    if (state.phase == GamePhase.finished) return;

    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) return;
    final leaver = state.players[idx];
    if (!leaver.isAlive) return;

    _ctx.invalidateSubmissions();

    final updated = [...state.players];
    updated[idx] = leaver.copyWith(isAlive: false, isReady: false);
    var next = state.copyWith(players: updated);

    if (state.phase == GamePhase.lobby) {
      _ctx.setState(next);
      return;
    }

    _ctx.eventPublisher.publish(
      PlayerEliminated(playerId: playerId, reason: EliminationReason.left),
    );

    final alive = next.alivePlayers;

    if (alive.length <= 1) {
      _ctx.timeoutScheduler.cancel();
      next = next.copyWith(phase: GamePhase.finished, currentTurn: null);
      _ctx.setState(next);
      _ctx.eventPublisher.publish(
        GameOver(
          result: GameResult.lastSurvivor(
            winnerId: alive.first.id,
            winnerNickname: alive.first.nickname,
            finalScores: {for (final p in updated) p.id: p.score},
          ),
        ),
      );
      return;
    }

    final currentTurn = state.currentTurn;
    if (currentTurn != null && currentTurn.playerId == playerId) {
      _ctx.timeoutScheduler.cancel();
      final nextTurn = _ctx.turnManager.advanceTurn(next);
      next = next.copyWith(currentTurn: nextTurn);
      _ctx.setState(next);
      _ctx.eventPublisher.publish(TurnStarted(turn: nextTurn));
      _ctx.timeoutScheduler.arm(nextTurn);
    } else {
      _ctx.setState(next);
    }
  }
}
