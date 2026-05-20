import 'dart:async';

import 'package:shared/generated/game.pb.dart' as pb;

import 'view_state.dart';

class Store {
  ViewState _state = const ViewState.initial();
  final _controller = StreamController<ViewState>.broadcast();

  ViewState get state => _state;
  Stream<ViewState> get stream => _controller.stream;

  void applyEvent(pb.ServerEvent event) {
    final next = _reduce(_state, event);
    _state = next;
    _controller.add(next);
  }

  void close() => _controller.close();

  ViewState _reduce(ViewState s, pb.ServerEvent event) {
    switch (event.whichEvent()) {
      case pb.ServerEvent_Event.joinAccepted:
        final ja = event.joinAccepted;
        return s.copyWith(
          roomId: event.roomId,
          myPlayerId: ja.playerId,
          mySessionToken: ja.sessionToken,
        );

      case pb.ServerEvent_Event.snapshot:
        final snap = event.snapshot;
        return s.copyWith(
          roomId: event.roomId,
          players: snap.room.players.map(_toPlayerView).toList(),
          phase: _toPhase(snap.room.status),
          currentTurn: snap.hasCurrentTurn()
              ? _toTurnView(snap.currentTurn)
              : null,
          recentWords: snap.wordHistory.map((e) => e.word).toList(),
        );

      case pb.ServerEvent_Event.playerJoined:
        final joined = _toPlayerView(event.playerJoined.player);
        final players = [
          ...s.players.where((p) => p.playerId != joined.playerId),
          joined,
        ];
        return s.copyWith(
          players: players,
          lastMessage: '${joined.nickname} 입장',
        );

      case pb.ServerEvent_Event.playerLeft:
        final pl = event.playerLeft;
        final players = s.players
            .where((p) => p.playerId != pl.playerId)
            .toList();
        final who =
            s.players
                .where((p) => p.playerId == pl.playerId)
                .firstOrNull
                ?.nickname ??
            pl.playerId;
        return s.copyWith(players: players, lastMessage: '$who 퇴장');

      case pb.ServerEvent_Event.playerReadyChanged:
        final prc = event.playerReadyChanged;
        final players = s.players.map((p) {
          if (p.playerId != prc.playerId) return p;
          return PlayerView(
            playerId: p.playerId,
            nickname: p.nickname,
            score: p.score,
            isAlive: p.isAlive,
            isReady: prc.ready,
            isConnected: p.isConnected,
          );
        }).toList();
        final nickname =
            s.players
                .where((p) => p.playerId == prc.playerId)
                .firstOrNull
                ?.nickname ??
            prc.playerId;
        return s.copyWith(
          players: players,
          lastMessage: '$nickname ${prc.ready ? "준비 완료" : "준비 취소"}',
        );

      case pb.ServerEvent_Event.gameStarted:
        final gs = event.gameStarted;
        return s.copyWith(
          phase: GamePhaseView.inProgress,
          currentTurn: _toTurnView(gs.firstTurn),
          lastMessage: '게임 시작!',
        );

      case pb.ServerEvent_Event.turnStarted:
        final ts = event.turnStarted;
        final turn = _toTurnView(ts.turn);
        final who =
            s.players
                .where((p) => p.playerId == turn.currentPlayerId)
                .firstOrNull
                ?.nickname ??
            turn.currentPlayerId;
        final chars = turn.requiredFirstChars.join('/');
        final suffix = chars.isNotEmpty ? ' (시작: $chars)' : '';
        return s.copyWith(currentTurn: turn, lastMessage: '$who의 차례$suffix');

      case pb.ServerEvent_Event.wordAccepted:
        final wa = event.wordAccepted;
        final players = s.players.map((p) {
          if (p.playerId != wa.playerId) return p;
          return PlayerView(
            playerId: p.playerId,
            nickname: p.nickname,
            score: wa.newScore,
            isAlive: p.isAlive,
            isReady: p.isReady,
            isConnected: p.isConnected,
          );
        }).toList();
        final words = [...s.recentWords, wa.word];
        return s.copyWith(
          players: players,
          recentWords: words,
          lastMessage: '✓ ${wa.word}',
        );

      case pb.ServerEvent_Event.wordRejected:
        final wr = event.wordRejected;
        return s.copyWith(
          lastMessage: '✗ ${wr.word} — ${_rejectMsg(wr.reason)}',
        );

      case pb.ServerEvent_Event.turnTimedOut:
        final tto = event.turnTimedOut;
        final who =
            s.players
                .where((p) => p.playerId == tto.playerId)
                .firstOrNull
                ?.nickname ??
            tto.playerId;
        return s.copyWith(lastMessage: '$who 시간 초과');

      case pb.ServerEvent_Event.playerEliminated:
        final pe = event.playerEliminated;
        final players = s.players.map((p) {
          if (p.playerId != pe.playerId) return p;
          return PlayerView(
            playerId: p.playerId,
            nickname: p.nickname,
            score: p.score,
            isAlive: false,
            isReady: p.isReady,
            isConnected: p.isConnected,
          );
        }).toList();
        final who =
            s.players
                .where((p) => p.playerId == pe.playerId)
                .firstOrNull
                ?.nickname ??
            pe.playerId;
        return s.copyWith(players: players, lastMessage: '$who 탈락');

      case pb.ServerEvent_Event.gameOver:
        final go = event.gameOver;
        final winner =
            s.players
                .where((p) => p.playerId == go.winnerPlayerId)
                .firstOrNull
                ?.nickname ??
            go.winnerPlayerId;
        return s.copyWith(
          phase: GamePhaseView.finished,
          clearTurn: true,
          lastMessage: '게임 종료! 우승자: $winner',
        );

      case pb.ServerEvent_Event.ping:
        return s;

      case pb.ServerEvent_Event.error:
        return s.copyWith(lastMessage: '[오류] ${event.error.message}');

      case pb.ServerEvent_Event.notSet:
        return s;
    }
  }

  PlayerView _toPlayerView(pb.Player p) => PlayerView(
    playerId: p.playerId,
    nickname: p.nickname,
    score: p.score,
    isAlive: p.isAlive,
    isReady: p.isReady,
    isConnected: p.isConnected,
  );

  TurnView _toTurnView(pb.Turn t) => TurnView(
    turnNumber: t.turnNumber,
    currentPlayerId: t.playerId,
    requiredFirstChars: t.requiredFirstChars.toList(),
    deadline: DateTime.fromMillisecondsSinceEpoch(t.deadline.toInt()),
  );

  GamePhaseView _toPhase(pb.RoomStatus status) => switch (status) {
    pb.RoomStatus.ROOM_STATUS_IN_PROGRESS => GamePhaseView.inProgress,
    pb.RoomStatus.ROOM_STATUS_FINISHED => GamePhaseView.finished,
    _ => GamePhaseView.lobby,
  };

  String _rejectMsg(pb.WordRejectReason r) => switch (r) {
    pb.WordRejectReason.WORD_REJECT_REASON_TOO_SHORT => '너무 짧은 단어',
    pb.WordRejectReason.WORD_REJECT_REASON_NOT_KOREAN => '한글 단어가 아님',
    pb.WordRejectReason.WORD_REJECT_REASON_DUPLICATE => '이미 사용된 단어',
    pb.WordRejectReason.WORD_REJECT_REASON_CHAIN_MISMATCH => '끝말 불일치',
    pb.WordRejectReason.WORD_REJECT_REASON_NOT_IN_DICTIONARY => '사전에 없는 단어',
    pb.WordRejectReason.WORD_REJECT_REASON_NOT_YOUR_TURN => '차례가 아님',
    _ => '거절',
  };
}
