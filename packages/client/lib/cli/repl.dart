import 'dart:convert' show LineSplitter;
import 'dart:io';

import 'package:shared/generated/game.pb.dart' as pb;

import '../commands/build_events.dart';
import '../network/stream_session.dart';
import '../state/store.dart';
import '../state/view_state.dart';

class Repl {
  final StreamSession _session;
  final Store _store;

  Repl(this._session, this._store);

  Future<void> run() async {
    print('--- 끝말잇기 CLI ---');
    print('명령: ready | unready | word <단어> | <한글단어> | leave');
    print('');

    final eventSub = _session.events.listen(
      (event) {
        _store.applyEvent(event);
        _printUpdate(_store.state, event);

        if (event.hasPing()) {
          _session.pong(event.ping.pingId);
        }
      },
      onError: (e) => print('[연결 오류] $e'),
      onDone: () => print('[서버 연결 종료]'),
    );

    await _readInputLoop();
    await eventSub.cancel();
    await _session.close();
    _store.close();
  }

  Future<void> _readInputLoop() async {
    await for (final line
        in stdin
            .transform(systemEncoding.decoder)
            .transform(const LineSplitter())) {
      final cmd = parseInput(line);
      switch (cmd) {
        case JoinCmd():
          _session.joinRoom(
            cmd.roomId,
            cmd.nickname,
            sessionToken: cmd.sessionToken,
          );
        case ReadyCmd():
          _session.ready(isReady: cmd.isReady);
          print(cmd.isReady ? '>> 준비 완료 전송' : '>> 준비 취소 전송');
        case SubmitCmd():
          _session.submitWord(cmd.word);
          print('>> 단어 제출: ${cmd.word}');
        case LeaveCmd():
          _session.leave();
          return;
        case UnknownCmd():
          _printHelp();
      }
    }
  }

  void _printUpdate(ViewState state, pb.ServerEvent event) {
    final msg = state.lastMessage;
    if (msg != null) print('[알림] $msg');

    _printStatus(state, event);
  }

  void _printStatus(ViewState state, pb.ServerEvent event) {
    switch (event.whichEvent()) {
      case pb.ServerEvent_Event.snapshot:
      case pb.ServerEvent_Event.gameStarted:
        _printFullState(state);
      case pb.ServerEvent_Event.turnStarted:
        _printTurn(state);
      default:
        break;
    }
  }

  void _printFullState(ViewState state) {
    print('');
    print('┌── 게임 상태: ${_phaseName(state.phase)} ──');
    print('│ 방: ${state.roomId}  내 아이디: ${state.myPlayerId}');
    for (final p in state.players) {
      final me = p.playerId == state.myPlayerId ? ' (나)' : '';
      final ready = p.isReady ? '[준비]' : '[대기]';
      final alive = p.isAlive ? '' : '[탈락]';
      print('│ $ready ${p.nickname}$me $alive score:${p.score}');
    }
    if (state.currentTurn != null) _printTurn(state);
    print('└──────────────────');
  }

  void _printTurn(ViewState state) {
    final turn = state.currentTurn;
    if (turn == null) return;
    final chars = turn.requiredFirstChars.isEmpty
        ? '아무글자'
        : turn.requiredFirstChars.join('/');
    final isMe = turn.currentPlayerId == state.myPlayerId;
    final deadline = turn.deadline.difference(DateTime.now()).inSeconds;
    print(
      isMe
          ? '>> 당신 차례! 시작 글자: $chars (${deadline}초 남음) — 단어를 입력하세요'
          : '>> 상대 차례. 시작 글자: $chars (${deadline}초 남음)',
    );
  }

  void _printHelp() {
    print('[사용법] ready | unready | word <단어> | <한글단어> | leave');
  }

  String _phaseName(GamePhaseView p) => switch (p) {
    GamePhaseView.lobby => '로비',
    GamePhaseView.inProgress => '게임 중',
    GamePhaseView.finished => '게임 종료',
    GamePhaseView.disconnected => '연결 끊김',
  };
}
