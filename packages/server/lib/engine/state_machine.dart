import '../domain/models/game_state.dart';

class StateMachine {
  static const Map<GamePhase, Set<GamePhase>> _allowed = {
    GamePhase.lobby: {
      GamePhase.lobby,
      GamePhase.starting,
      GamePhase.inTurn,
      GamePhase.finished,
    },
    GamePhase.starting: {
      GamePhase.starting,
      GamePhase.inTurn,
      GamePhase.finished,
    },
    GamePhase.inTurn: {
      GamePhase.inTurn,
      GamePhase.betweenTurns,
      GamePhase.finished,
    },
    GamePhase.betweenTurns: {
      GamePhase.betweenTurns,
      GamePhase.inTurn,
      GamePhase.finished,
    },
    GamePhase.finished: {GamePhase.finished},
  };

  bool canTransition(GamePhase from, GamePhase to) {
    return _allowed[from]?.contains(to) ?? false;
  }

  void assertTransition(GamePhase from, GamePhase to) {
    if (!canTransition(from, to)) {
      throw StateError('Illegal GamePhase transition: $from -> $to');
    }
  }
}
