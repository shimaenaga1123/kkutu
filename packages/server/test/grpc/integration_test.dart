import 'dart:async';

import 'package:grpc/grpc.dart';
import 'package:shared/generated/game.pb.dart' as pb;
import 'package:shared/generated/game.pbgrpc.dart';
import 'package:server/grpc/game_service_impl.dart';
import 'package:server/rooms/identity.dart';
import 'package:server/rooms/room_registry.dart';
import 'package:server/test_doubles/fake_clock.dart';
import 'package:server/test_doubles/fake_dictionary.dart';
import 'package:test/test.dart';

const _testPort = 50099;

Future<(Server, GameServiceClient, GameServiceClient)> setup() async {
  final dictionary = FakeDictionary.of([
    '사과',
    '과자',
    '자두',
    '두부',
    '부채',
    '채소',
    '소나무',
    '무지개',
  ]);
  final clock = FakeClock();
  final identities = IdentityService();
  final registry = RoomRegistry(dictionary: dictionary, clock: clock);

  final server = Server.create(
    services: [GameServiceImpl(registry: registry, identities: identities)],
  );
  await server.serve(port: _testPort);

  ClientChannel makeChannel() => ClientChannel(
    'localhost',
    port: _testPort,
    options: const ChannelOptions(credentials: ChannelCredentials.insecure()),
  );

  return (
    server,
    GameServiceClient(makeChannel()),
    GameServiceClient(makeChannel()),
  );
}

typedef PlayHandle = ({
  StreamController<pb.ClientEvent> out,
  List<pb.ServerEvent> events,
  StreamSubscription<pb.ServerEvent> sub,
});

PlayHandle attach(GameServiceClient client) {
  final out = StreamController<pb.ClientEvent>();
  final events = <pb.ServerEvent>[];
  final sub = client.play(out.stream).listen(events.add, onError: (_) {});
  return (out: out, events: events, sub: sub);
}

Future<void> detach(PlayHandle h) async {
  await h.sub.cancel();
  if (!h.out.isClosed) unawaited(h.out.close());
}

void main() {
  late Server server;
  late GameServiceClient client1;
  late GameServiceClient client2;

  setUp(() async {
    (server, client1, client2) = await setup();
  });

  tearDown(() async {
    await server.shutdown();
  });

  group('ListRooms', () {
    test('초기에 빈 목록 반환', () async {
      final resp = await client1.listRooms(pb.ListRoomsRequest());
      expect(resp.rooms, isEmpty);
    });

    test('방 생성 후 목록에 나타남', () async {
      await client1.createRoom(
        pb.CreateRoomRequest(
          hostNickname: 'Alice',
          settings: pb.GameSettings(turnTimeLimitMs: 30000),
        ),
      );
      final resp = await client1.listRooms(pb.ListRoomsRequest());
      expect(resp.rooms.length, equals(1));
    });
  });

  group('CreateRoom', () {
    test('유효한 Room 반환', () async {
      final room = await client1.createRoom(
        pb.CreateRoomRequest(
          hostNickname: 'Alice',
          settings: pb.GameSettings(turnTimeLimitMs: 30000, minWordLength: 2),
        ),
      );
      expect(room.roomId, isNotEmpty);
      expect(room.status, equals(pb.RoomStatus.ROOM_STATUS_LOBBY));
    });
  });

  group('Play stream', () {
    test('첫 메시지가 JoinRoom이 아니면 Error 이벤트 후 스트림 종료', () async {
      final out = StreamController<pb.ClientEvent>();
      final events = <pb.ServerEvent>[];
      final done = Completer<void>();

      final sub = client1
          .play(out.stream)
          .listen(
            events.add,
            onDone: done.complete,
            onError: (_) => done.complete(),
          );

      out.add(pb.ClientEvent(ready: pb.Ready(ready: true)));

      await done.future.timeout(const Duration(seconds: 5));
      await sub.cancel();

      expect(events.any((e) => e.hasError()), isTrue);
      expect(
        events.firstWhere((e) => e.hasError()).error.code,
        equals(pb.ErrorCode.ERROR_CODE_INVALID_FIRST_MESSAGE),
      );
    });

    test('존재하지 않는 방 JoinRoom → Error(ROOM_NOT_FOUND)', () async {
      final out = StreamController<pb.ClientEvent>();
      final events = <pb.ServerEvent>[];
      final done = Completer<void>();

      final sub = client1
          .play(out.stream)
          .listen(
            events.add,
            onDone: done.complete,
            onError: (_) => done.complete(),
          );

      out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: 'no-such-room', nickname: 'Alice'),
        ),
      );

      await done.future.timeout(const Duration(seconds: 5));
      await sub.cancel();

      expect(events.any((e) => e.hasError()), isTrue);
      expect(
        events.firstWhere((e) => e.hasError()).error.code,
        equals(pb.ErrorCode.ERROR_CODE_ROOM_NOT_FOUND),
      );
    });

    test('두 클라이언트가 방 입장 → JoinAccepted + RoomSnapshot 수신', () async {
      final room = await client1.createRoom(
        pb.CreateRoomRequest(
          hostNickname: 'Alice',
          settings: pb.GameSettings(turnTimeLimitMs: 30000),
        ),
      );

      final h1 = attach(client1);
      final h2 = attach(client2);

      h1.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Alice'),
        ),
      );
      h2.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Bob'),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 300));

      await detach(h1);
      await detach(h2);

      expect(
        h1.events.any((e) => e.hasJoinAccepted()),
        isTrue,
        reason: 'client1이 JoinAccepted 수신',
      );
      expect(
        h1.events.any((e) => e.hasSnapshot()),
        isTrue,
        reason: 'client1이 RoomSnapshot 수신',
      );
      expect(
        h2.events.any((e) => e.hasJoinAccepted()),
        isTrue,
        reason: 'client2가 JoinAccepted 수신',
      );
    });

    test('두 플레이어 Ready → GameStarted + TurnStarted 수신', () async {
      final room = await client1.createRoom(
        pb.CreateRoomRequest(
          hostNickname: 'Alice',
          settings: pb.GameSettings(turnTimeLimitMs: 30000),
        ),
      );

      final h1 = attach(client1);
      final h2 = attach(client2);

      h1.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Alice'),
        ),
      );
      h2.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Bob'),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 200));

      h1.out.add(pb.ClientEvent(ready: pb.Ready(ready: true)));
      h2.out.add(pb.ClientEvent(ready: pb.Ready(ready: true)));

      await Future<void>.delayed(const Duration(milliseconds: 300));

      await detach(h1);
      await detach(h2);

      expect(
        h1.events.any((e) => e.hasGameStarted()),
        isTrue,
        reason: 'GameStarted 브로드캐스트 수신',
      );
      expect(
        h1.events.any((e) => e.hasTurnStarted()),
        isTrue,
        reason: 'TurnStarted 브로드캐스트 수신',
      );
    });

    test('비차례 플레이어 단어 제출 → WordAccepted 미발행', () async {
      final room = await client1.createRoom(
        pb.CreateRoomRequest(
          hostNickname: 'Alice',
          settings: pb.GameSettings(turnTimeLimitMs: 30000),
        ),
      );

      final h1 = attach(client1);
      final h2 = attach(client2);

      h1.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Alice'),
        ),
      );
      h2.out.add(
        pb.ClientEvent(
          join: pb.JoinRoom(roomId: room.roomId, nickname: 'Bob'),
        ),
      );

      await Future<void>.delayed(const Duration(milliseconds: 200));

      h1.out.add(pb.ClientEvent(ready: pb.Ready(ready: true)));
      h2.out.add(pb.ClientEvent(ready: pb.Ready(ready: true)));

      await Future<void>.delayed(const Duration(milliseconds: 300));

      final myId = h1.events
          .firstWhere((e) => e.hasJoinAccepted())
          .joinAccepted
          .playerId;
      final currentPlayerId = h1.events
          .lastWhere((e) => e.hasTurnStarted())
          .turnStarted
          .turn
          .playerId;

      if (currentPlayerId != myId) {
        final before = h1.events.where((e) => e.hasWordAccepted()).length;
        h1.out.add(pb.ClientEvent(submit: pb.SubmitWord(word: '사과')));
        await Future<void>.delayed(const Duration(milliseconds: 200));
        final after = h1.events.where((e) => e.hasWordAccepted()).length;
        expect(
          after,
          equals(before),
          reason: '비차례 제출은 WordAccepted를 발생시키지 않아야 함',
        );
      }

      await detach(h1);
      await detach(h2);
    });
  });
}
