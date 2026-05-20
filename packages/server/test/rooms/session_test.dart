import 'dart:async';

import 'package:shared/generated/game.pb.dart' as pb;
import 'package:server/domain/models/game_settings.dart';
import 'package:server/rooms/identity.dart';
import 'package:server/rooms/room.dart';
import 'package:server/rooms/session.dart';
import 'package:server/test_doubles/fake_clock.dart';
import 'package:server/test_doubles/fake_dictionary.dart';
import 'package:test/test.dart';

Session makeSession({GameSettings? settings}) {
  final identities = IdentityService();
  final room = RoomInfo(
    roomId: 'test-room',
    hostPlayerId: '',
    settings: settings ?? const GameSettings(),
    createdAt: DateTime(2025),
  );
  return Session(
    room: room,
    dictionary: FakeDictionary.of(['사과', '과자', '자두', '두부', '부채', '채소']),
    clock: FakeClock(),
    identities: identities,
  );
}

StreamController<pb.ServerEvent> fakeOutgoing() =>
    StreamController<pb.ServerEvent>.broadcast();

void main() {
  group('Session.join', () {
    test('첫 입장 시 JoinAccepted + RoomSnapshot 수신', () async {
      final session = makeSession();
      final out = fakeOutgoing();
      final events = <pb.ServerEvent>[];
      out.stream.listen(events.add);

      await session.join(null, 'Alice', out);
      await Future<void>.delayed(Duration.zero);

      final types = events.map((e) => e.whichEvent()).toList();
      expect(types, contains(pb.ServerEvent_Event.joinAccepted));
      expect(types, contains(pb.ServerEvent_Event.snapshot));

      final accepted = events.firstWhere((e) => e.hasJoinAccepted());
      expect(accepted.joinAccepted.playerId, isNotEmpty);
      expect(accepted.joinAccepted.sessionToken, isNotEmpty);

      await session.dispose();
    });

    test('두 번째 플레이어 입장 시 첫 플레이어에게 PlayerJoined 브로드캐스트', () async {
      final session = makeSession();
      final out1 = fakeOutgoing();
      final out2 = fakeOutgoing();
      final events1 = <pb.ServerEvent>[];
      out1.stream.listen(events1.add);

      await session.join(null, 'Alice', out1);
      events1.clear();

      await session.join(null, 'Bob', out2);
      await Future<void>.delayed(Duration.zero);

      expect(events1.any((e) => e.hasPlayerJoined()), isTrue);

      await session.dispose();
    });

    test('sessionToken으로 재접속 시 새 슬롯 미발급', () async {
      final session = makeSession();
      final out1 = fakeOutgoing();
      final slot = await session.join(null, 'Alice', out1);
      final token = slot.sessionToken;
      final playerId = slot.playerId;

      session.disconnect(playerId);
      await Future<void>.delayed(Duration.zero);

      final out2 = fakeOutgoing();
      final reSlot = await session.join(token, 'Alice', out2);
      expect(reSlot.playerId, equals(playerId));
      expect(reSlot.sessionToken, equals(token));

      await session.dispose();
    });
  });

  group('Session.setReady', () {
    test('PlayerReadyChanged 브로드캐스트', () async {
      final session = makeSession();
      final out = fakeOutgoing();
      final events = <pb.ServerEvent>[];
      out.stream.listen(events.add);

      final slot = await session.join(null, 'Alice', out);
      events.clear();

      await session.setReady(slot.playerId, true);
      await Future<void>.delayed(Duration.zero);

      expect(events.any((e) => e.hasPlayerReadyChanged()), isTrue);
      final prc = events
          .firstWhere((e) => e.hasPlayerReadyChanged())
          .playerReadyChanged;
      expect(prc.playerId, equals(slot.playerId));
      expect(prc.ready, isTrue);

      await session.dispose();
    });

    test('2인 모두 ready → GameStarted 브로드캐스트', () async {
      final session = makeSession();
      final out1 = fakeOutgoing();
      final out2 = fakeOutgoing();
      final events = <pb.ServerEvent>[];
      out1.stream.listen(events.add);

      final slot1 = await session.join(null, 'Alice', out1);
      final slot2 = await session.join(null, 'Bob', out2);
      events.clear();

      await session.setReady(slot1.playerId, true);
      await session.setReady(slot2.playerId, true);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(events.any((e) => e.hasGameStarted()), isTrue);

      await session.dispose();
    });
  });

  group('Session.disconnect + 재접속', () {
    test('disconnect 후 isEmpty는 false (grace period 중)', () async {
      final session = makeSession();
      final out = fakeOutgoing();
      final slot = await session.join(null, 'Alice', out);

      session.disconnect(slot.playerId);
      expect(session.isEmpty, isFalse);

      await session.dispose();
    });

    test('모든 클라이언트 없으면 isEmpty는 true', () async {
      final session = makeSession();
      expect(session.isEmpty, isTrue);
      await session.dispose();
    });
  });

  group('Session.leaveVoluntarily', () {
    test('PlayerLeft(VOLUNTARY) 브로드캐스트', () async {
      final session = makeSession();
      final out1 = fakeOutgoing();
      final out2 = fakeOutgoing();
      final events1 = <pb.ServerEvent>[];
      out1.stream.listen(events1.add);

      final slot1 = await session.join(null, 'Alice', out1);
      await session.join(null, 'Bob', out2);
      events1.clear();

      await session.leaveVoluntarily(slot1.playerId);
      await Future<void>.delayed(Duration.zero);

      final left = events1.where((e) => e.hasPlayerLeft()).toList();
      expect(left, isNotEmpty);
      expect(
        left.first.playerLeft.reason,
        equals(pb.PlayerLeftReason.PLAYER_LEFT_REASON_VOLUNTARY),
      );

      await session.dispose();
    });
  });

  group('Session.buildSnapshot', () {
    test('로비 상태 스냅샷에 플레이어 목록 포함', () async {
      final session = makeSession();
      final out = fakeOutgoing();
      final slot = await session.join(null, 'Alice', out);

      final snap = session.buildSnapshot();
      expect(snap.room.players.map((p) => p.playerId), contains(slot.playerId));

      await session.dispose();
    });
  });
}
