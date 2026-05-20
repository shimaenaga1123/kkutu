import 'dart:io';

import 'package:shared/generated/game.pb.dart' as pb;

import 'package:client/network/game_client.dart';
import 'package:client/network/stream_session.dart';
import 'package:client/cli/repl.dart';
import 'package:client/state/store.dart';

void _usage() {
  print('사용법:');
  print('  dart run client:client create <닉네임>        — 방 생성 후 입장');
  print('  dart run client:client join <방ID> <닉네임>   — 기존 방 입장');
  print('  dart run client:client list                    — 방 목록 조회');
  exit(1);
}

Future<void> main(List<String> args) async {
  if (args.isEmpty) _usage();

  final client = GameClient();

  try {
    switch (args[0]) {
      case 'list':
        final rooms = await client.listRooms();
        if (rooms.isEmpty) {
          print('열린 방이 없습니다.');
        } else {
          for (final r in rooms) {
            final status = _statusName(r.status);
            print('${r.roomId}  [$status]  players: ${r.players.length}');
          }
        }
        await client.dispose();

      case 'create':
        if (args.length < 2) _usage();
        final nickname = args[1];
        final room = await client.createRoom(hostNickname: nickname);
        print('방 생성됨: ${room.roomId}');
        print('입장 중...');
        final session = client.play();
        session.joinRoom(room.roomId, nickname);
        await _runRepl(session);
        await client.dispose();

      case 'join':
        if (args.length < 3) _usage();
        final roomId = args[1];
        final nickname = args[2];
        final session = client.play();
        session.joinRoom(roomId, nickname);
        await _runRepl(session);
        await client.dispose();

      default:
        _usage();
    }
  } catch (e) {
    print('[오류] $e');
    await client.dispose();
    exit(1);
  }
}

Future<void> _runRepl(StreamSession session) async {
  final store = Store();
  final repl = Repl(session, store);
  await repl.run();
}

String _statusName(pb.RoomStatus s) => switch (s) {
  pb.RoomStatus.ROOM_STATUS_LOBBY => '로비',
  pb.RoomStatus.ROOM_STATUS_IN_PROGRESS => '게임 중',
  pb.RoomStatus.ROOM_STATUS_FINISHED => '종료',
  _ => '알 수 없음',
};
