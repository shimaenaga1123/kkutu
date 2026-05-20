import 'package:freezed_annotation/freezed_annotation.dart';
import 'player.dart';
import 'word.dart';
import 'turn.dart';

part 'game_state.freezed.dart';

enum GamePhase { lobby, starting, inTurn, betweenTurns, finished }

@freezed
abstract class GameState with _$GameState {
  const GameState._();

  const factory GameState({
    required GamePhase phase,
    required List<Player> players,
    required Set<String> usedWords,
    required List<Word> wordHistory,
    Turn? currentTurn,
    @Default(0) int roundNumber,
  }) = _GameState;

  factory GameState.initial() => const GameState(
    phase: GamePhase.lobby,
    players: [],
    usedWords: {},
    wordHistory: [],
  );

  Player? get currentPlayer {
    if (currentTurn == null) return null;
    return players.firstWhere((p) => p.id == currentTurn!.playerId);
  }

  List<Player> get alivePlayers => players.where((p) => p.isAlive).toList();

  bool get isFinished => phase == GamePhase.finished;
}
