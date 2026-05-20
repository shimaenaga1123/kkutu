import 'dart:async';

import 'package:fixnum/fixnum.dart' as fixnum;
import 'package:grpc/grpc.dart';
import 'package:shared/generated/game.pb.dart' as pb;
import 'package:shared/generated/game.pbgrpc.dart';

import '../domain/models/game_settings.dart' as domain;
import '../rooms/identity.dart';
import '../rooms/room_registry.dart';
import '../rooms/session.dart';

class GameServiceImpl extends GameServiceBase {
  final RoomRegistry _registry;
  final IdentityService _identities;

  GameServiceImpl({
    required RoomRegistry registry,
    required IdentityService identities,
  }) : _registry = registry,
       _identities = identities;

  @override
  Future<pb.ListRoomsResponse> listRooms(
    ServiceCall call,
    pb.ListRoomsRequest request,
  ) async {
    final all = _registry.all();
    final rooms = all.map((entry) {
      final (_, session) = entry;
      return session.buildSnapshot().room;
    }).toList();

    return pb.ListRoomsResponse(rooms: rooms, total: rooms.length);
  }

  @override
  Future<pb.Room> createRoom(
    ServiceCall call,
    pb.CreateRoomRequest request,
  ) async {
    final protoSettings = request.settings;
    final settings = domain.GameSettings(
      turnTimeLimit: protoSettings.turnTimeLimitMs > 0
          ? protoSettings.turnTimeLimitMs ~/ 1000
          : 30,
      minWordLength: protoSettings.minWordLength > 0
          ? protoSettings.minWordLength
          : 2,
      allowDuim: protoSettings.allowDuim,
      maxConsecutiveFailures: protoSettings.maxConsecutiveFailures > 0
          ? protoSettings.maxConsecutiveFailures
          : 3,
      eliminationOnTimeout: protoSettings.eliminationOnTimeout,
    );

    final (session, _) = _registry.createRoom(settings, _identities);
    return session.buildSnapshot().room;
  }

  @override
  Stream<pb.ServerEvent> play(
    ServiceCall call,
    Stream<pb.ClientEvent> request,
  ) {
    final outgoing = StreamController<pb.ServerEvent>();

    _handlePlay(call, request, outgoing);

    return outgoing.stream;
  }

  Future<void> _handlePlay(
    ServiceCall call,
    Stream<pb.ClientEvent> request,
    StreamController<pb.ServerEvent> outgoing,
  ) async {
    String? playerId;
    Session? session;

    Future<void> closeWithError(
      pb.ErrorCode code,
      String message,
      String roomId,
    ) async {
      if (!outgoing.isClosed) {
        outgoing.add(
          pb.ServerEvent(
            eventId: fixnum.Int64(0),
            roomId: roomId,
            emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
            error: pb.Error(code: code, message: message),
          ),
        );
        await outgoing.close();
      }
    }

    try {
      await for (final clientEvent in request) {
        if (playerId == null) {
          if (!clientEvent.hasJoin()) {
            await closeWithError(
              pb.ErrorCode.ERROR_CODE_INVALID_FIRST_MESSAGE,
              'First message must be JoinRoom',
              '',
            );
            return;
          }

          final join = clientEvent.join;
          session = _registry.find(join.roomId);

          if (session == null) {
            await closeWithError(
              pb.ErrorCode.ERROR_CODE_ROOM_NOT_FOUND,
              'Room not found: ${join.roomId}',
              join.roomId,
            );
            return;
          }

          final slot = await session.join(
            join.sessionToken.isEmpty ? null : join.sessionToken,
            join.nickname,
            outgoing,
          );
          playerId = slot.playerId;
          continue;
        }

        final s = session!;
        final pid = playerId;

        switch (clientEvent.whichEvent()) {
          case pb.ClientEvent_Event.ready:
            unawaited(s.setReady(pid, clientEvent.ready.ready));
          case pb.ClientEvent_Event.submit:
            final word = clientEvent.submit.word;
            if (word.isNotEmpty) {
              unawaited(s.submitWord(pid, word));
            }
          case pb.ClientEvent_Event.leave:
            unawaited(s.leaveVoluntarily(pid));
            return;
          case pb.ClientEvent_Event.pong:
            break;
          case pb.ClientEvent_Event.join:
            break;
          case pb.ClientEvent_Event.notSet:
            break;
        }
      }
    } catch (e, st) {
      print('[play] error for player $playerId: $e\n$st');
    } finally {
      if (playerId != null && session != null) {
        session.disconnect(playerId);
      }
      if (!outgoing.isClosed) {
        await outgoing.close();
      }
    }
  }
}
