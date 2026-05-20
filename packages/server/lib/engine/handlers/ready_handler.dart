import '../../domain/events/game_event.dart';
import '../../domain/models/game_state.dart';
import '../engine_context.dart';

class ReadyHandler {
  final EngineContext _ctx;

  ReadyHandler(this._ctx);

  Future<void> handle(String playerId) async {
    final state = _ctx.state;
    if (state.phase != GamePhase.lobby) return;

    final idx = state.players.indexWhere((p) => p.id == playerId);
    if (idx < 0) return;
    if (state.players[idx].isReady) return;

    final updated = [...state.players];
    updated[idx] = updated[idx].copyWith(isReady: true);

    var next = state.copyWith(players: updated);
    _ctx.eventPublisher.publish(PlayerReady(playerId: playerId));

    final allReady = updated.every((p) => p.isReady);
    if (!allReady || updated.length < 2) {
      _ctx.setState(next);
      return;
    }

    final firstTurn = _ctx.turnManager.createFirstTurn(next);
    next = next.copyWith(
      phase: GamePhase.inTurn,
      currentTurn: firstTurn,
      roundNumber: 1,
    );
    _ctx.setState(next);

    _ctx.eventPublisher.publish(GameStarted(firstTurn: firstTurn));
    _ctx.eventPublisher.publish(TurnStarted(turn: firstTurn));
    _ctx.timeoutScheduler.arm(firstTurn);
  }
}
