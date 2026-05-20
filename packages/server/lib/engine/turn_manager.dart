import 'package:characters/characters.dart';

import '../domain/models/game_settings.dart';
import '../domain/models/game_state.dart';
import '../domain/models/player.dart';
import '../domain/models/turn.dart';
import '../domain/models/word.dart';
import '../domain/ports/clock_port.dart';
import '../domain/rules/duim/duim_mapper.dart';

class TurnManager {
  final GameSettings _settings;
  final ClockPort _clock;

  TurnManager({required GameSettings settings, required ClockPort clock})
    : _settings = settings,
      _clock = clock;

  Turn createFirstTurn(GameState state) {
    final first = _firstAlivePlayer(state);
    return Turn.start(
      turnNumber: 1,
      playerId: first.id,
      requiredFirstChars: const {},
      timeLimit: _settings.turnTimeLimit,
      now: _clock.now(),
    );
  }

  Turn createNextTurn(GameState state, Word lastWord) {
    final next = _nextAlivePlayer(state);
    final lastChar = lastWord.normalized.characters.last;
    return Turn.start(
      turnNumber: (state.currentTurn?.turnNumber ?? 0) + 1,
      playerId: next.id,
      requiredFirstChars: duimEquivalents(
        lastChar,
        allowDuim: _settings.allowDuim,
      ),
      timeLimit: _settings.turnTimeLimit,
      now: _clock.now(),
    );
  }

  Turn advanceTurn(GameState state) {
    final next = _nextAlivePlayer(state);
    return Turn.start(
      turnNumber: (state.currentTurn?.turnNumber ?? 0) + 1,
      playerId: next.id,
      requiredFirstChars:
          state.currentTurn?.requiredFirstChars ?? const <String>{},
      timeLimit: _settings.turnTimeLimit,
      now: _clock.now(),
    );
  }

  Player _firstAlivePlayer(GameState state) {
    final alive = state.alivePlayers;
    if (alive.isEmpty) {
      throw StateError('No alive players to start a turn');
    }
    return alive.first;
  }

  Player _nextAlivePlayer(GameState state) {
    final players = state.players;
    final alive = state.alivePlayers;
    if (alive.isEmpty) {
      throw StateError('No alive players remain');
    }
    final currentId = state.currentTurn?.playerId;
    if (currentId == null) return alive.first;

    final currentIdx = players.indexWhere((p) => p.id == currentId);
    final n = players.length;
    for (var step = 1; step <= n; step++) {
      final candidate = players[(currentIdx + step) % n];
      if (candidate.isAlive) return candidate;
    }
    throw StateError('No alive players found via rotation');
  }
}
