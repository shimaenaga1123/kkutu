import 'dart:async';

import 'package:fixnum/fixnum.dart' as fixnum;
import 'package:grpc/grpc.dart';
import 'package:shared/generated/game.pb.dart' as pb;
import 'package:shared/generated/game.pbgrpc.dart';

class StreamSession {
  final StreamController<pb.ClientEvent> _outgoing =
      StreamController<pb.ClientEvent>();

  late final ResponseStream<pb.ServerEvent> _incoming;
  int _clientEventId = 1;
  bool _closed = false;

  StreamSession(GameServiceClient stub) {
    _incoming = stub.play(_outgoing.stream);
  }

  Stream<pb.ServerEvent> get events => _incoming;

  void joinRoom(String roomId, String nickname, {String? sessionToken}) {
    _send(
      pb.ClientEvent(
        join: pb.JoinRoom(
          roomId: roomId,
          nickname: nickname,
          sessionToken: sessionToken ?? '',
        ),
      ),
    );
  }

  void ready({bool isReady = true}) {
    _send(pb.ClientEvent(ready: pb.Ready(ready: isReady)));
  }

  void submitWord(String word) {
    _send(pb.ClientEvent(submit: pb.SubmitWord(word: word)));
  }

  void leave() {
    _send(pb.ClientEvent(leave: pb.LeaveRoom()));
    close();
  }

  void pong(fixnum.Int64 pingId) {
    _send(pb.ClientEvent(pong: pb.Pong(pingId: pingId)));
  }

  void _send(pb.ClientEvent event) {
    if (_closed) return;
    event.clientEventId = fixnum.Int64(_clientEventId++);
    _outgoing.add(event);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _outgoing.close();
  }
}
