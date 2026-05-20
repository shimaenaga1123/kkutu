class PlayerView {
  final String playerId;
  final String nickname;
  final int score;
  final bool isAlive;
  final bool isReady;
  final bool isConnected;

  const PlayerView({
    required this.playerId,
    required this.nickname,
    required this.score,
    required this.isAlive,
    required this.isReady,
    required this.isConnected,
  });
}

class TurnView {
  final int turnNumber;
  final String currentPlayerId;
  final List<String> requiredFirstChars;
  final DateTime deadline;

  const TurnView({
    required this.turnNumber,
    required this.currentPlayerId,
    required this.requiredFirstChars,
    required this.deadline,
  });
}

enum GamePhaseView { lobby, inProgress, finished, disconnected }

class ViewState {
  final String roomId;
  final String myPlayerId;
  final String mySessionToken;
  final GamePhaseView phase;
  final List<PlayerView> players;
  final TurnView? currentTurn;
  final List<String> recentWords;
  final String? lastMessage;

  const ViewState({
    required this.roomId,
    required this.myPlayerId,
    required this.mySessionToken,
    required this.phase,
    required this.players,
    this.currentTurn,
    required this.recentWords,
    this.lastMessage,
  });

  const ViewState.initial()
    : roomId = '',
      myPlayerId = '',
      mySessionToken = '',
      phase = GamePhaseView.lobby,
      players = const [],
      currentTurn = null,
      recentWords = const [],
      lastMessage = null;

  ViewState copyWith({
    String? roomId,
    String? myPlayerId,
    String? mySessionToken,
    GamePhaseView? phase,
    List<PlayerView>? players,
    TurnView? currentTurn,
    bool clearTurn = false,
    List<String>? recentWords,
    String? lastMessage,
  }) {
    return ViewState(
      roomId: roomId ?? this.roomId,
      myPlayerId: myPlayerId ?? this.myPlayerId,
      mySessionToken: mySessionToken ?? this.mySessionToken,
      phase: phase ?? this.phase,
      players: players ?? this.players,
      currentTurn: clearTurn ? null : (currentTurn ?? this.currentTurn),
      recentWords: recentWords ?? this.recentWords,
      lastMessage: lastMessage ?? this.lastMessage,
    );
  }

  PlayerView? get myPlayer =>
      players.where((p) => p.playerId == myPlayerId).firstOrNull;

  bool get isMyTurn => currentTurn?.currentPlayerId == myPlayerId;
}
