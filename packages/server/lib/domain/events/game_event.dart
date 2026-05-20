import '../models/game_result.dart';
import '../models/game_settings.dart';
import '../models/player.dart';
import '../models/turn.dart';

sealed class GameEvent {
  const GameEvent();
}

final class GameCreated extends GameEvent {
  final GameSettings settings;
  final List<Player> players;

  const GameCreated({required this.settings, required this.players});
}

final class PlayerReady extends GameEvent {
  final String playerId;

  const PlayerReady({required this.playerId});
}

final class GameStarted extends GameEvent {
  final Turn firstTurn;

  const GameStarted({required this.firstTurn});
}

final class TurnStarted extends GameEvent {
  final Turn turn;

  const TurnStarted({required this.turn});
}

final class WordSubmitted extends GameEvent {
  final String playerId;
  final String word;

  const WordSubmitted({required this.playerId, required this.word});
}

final class WordAccepted extends GameEvent {
  final String playerId;
  final String word;
  final Set<String> nextRequiredChars;

  const WordAccepted({
    required this.playerId,
    required this.word,
    required this.nextRequiredChars,
  });
}

final class WordRejected extends GameEvent {
  final String playerId;
  final String word;
  final RejectionReason reason;

  const WordRejected({
    required this.playerId,
    required this.word,
    required this.reason,
  });
}

final class TurnTimedOut extends GameEvent {
  final String playerId;

  const TurnTimedOut({required this.playerId});
}

final class PlayerEliminated extends GameEvent {
  final String playerId;
  final EliminationReason reason;

  const PlayerEliminated({required this.playerId, required this.reason});
}

final class GameOver extends GameEvent {
  final GameResult result;

  const GameOver({required this.result});
}

enum RejectionReason {
  tooShort,
  notKorean,
  duplicate,
  chainMismatch,
  notInDictionary,
}

enum EliminationReason { timeout, consecutiveFailures, left }
