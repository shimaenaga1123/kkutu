import 'package:grpc/grpc.dart';
import 'package:shared/generated/game.pb.dart' as pb;
import 'package:shared/generated/game.pbgrpc.dart';

import 'stream_session.dart';

class GameClient {
  final ClientChannel _channel;
  late final GameServiceClient _stub;

  GameClient({String host = 'localhost', int port = 50051})
    : _channel = ClientChannel(
        host,
        port: port,
        options: const ChannelOptions(
          credentials: ChannelCredentials.insecure(),
        ),
      ) {
    _stub = GameServiceClient(_channel);
  }

  Future<List<pb.Room>> listRooms() async {
    final resp = await _stub.listRooms(pb.ListRoomsRequest());
    return resp.rooms;
  }

  Future<pb.Room> createRoom({
    required String hostNickname,
    pb.GameSettings? settings,
  }) async {
    return _stub.createRoom(
      pb.CreateRoomRequest(
        hostNickname: hostNickname,
        settings: settings ?? pb.GameSettings(),
      ),
    );
  }

  StreamSession play() => StreamSession(_stub);

  Future<void> dispose() => _channel.shutdown();
}
