import 'dart:async';

import 'package:fixnum/fixnum.dart' as fixnum;
import 'package:shared/generated/game.pb.dart' as pb;

import '../domain/events/game_event.dart';
import '../domain/models/game_settings.dart';
import '../domain/models/game_state.dart';
import '../domain/models/player.dart';
import '../domain/ports/clock_port.dart';
import '../domain/ports/dictionary_port.dart';
import '../engine/game_engine.dart';
import '../grpc/mappers/event_to_proto.dart';
import 'identity.dart';
import 'room.dart';

class _DisconnectedSlot {
  final String playerId;
  final DateTime disconnectedAt;
  Timer? graceTimer;

  _DisconnectedSlot({required this.playerId, required this.disconnectedAt});
}

class Session {
  final RoomInfo room;
  final DictionaryPort _dictionary;
  final ClockPort _clock;
  final IdentityService _identities;

  final _slots = <String, PlayerSlot>{};
  final _readyPlayers = <String>{};
  final _clients = <String, StreamController<pb.ServerEvent>>{};
  final _disconnected = <String, _DisconnectedSlot>{};

  GameEngine? _engine;
  StreamSubscription<GameEvent>? _engineSub;
  int _nextEventId = 1;
  final _wordHistory = <pb.WordEntry>[];
  final _eventToProto = EventToProto();

  static const _gracePeriod = Duration(seconds: 30);

  Session({
    required this.room,
    required DictionaryPort dictionary,
    required ClockPort clock,
    required IdentityService identities,
  }) : _dictionary = dictionary,
       _clock = clock,
       _identities = identities;

  Future<PlayerSlot> join(
    String? sessionToken,
    String nickname,
    StreamController<pb.ServerEvent> outgoing,
  ) async {
    PlayerSlot slot;

    if (sessionToken != null && sessionToken.isNotEmpty) {
      final existing = _identities.findByToken(sessionToken);
      if (existing != null && _disconnected.containsKey(existing.playerId)) {
        _disconnected[existing.playerId]?.graceTimer?.cancel();
        _disconnected.remove(existing.playerId);
        existing.isConnected = true;
        _clients[existing.playerId] = outgoing;
        return existing;
      }
    }

    slot = _identities.issue(nickname);
    _slots[slot.playerId] = slot;

    final playerProto = pb.Player(
      playerId: slot.playerId,
      nickname: slot.nickname,
      score: 0,
      isAlive: true,
      isReady: false,
      consecutiveFailures: 0,
    );

    _broadcastRaw(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        playerJoined: pb.PlayerJoined(player: playerProto),
      ),
    );

    _clients[slot.playerId] = outgoing;

    outgoing.add(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        joinAccepted: pb.JoinAccepted(
          playerId: slot.playerId,
          sessionToken: slot.sessionToken,
        ),
      ),
    );

    outgoing.add(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        snapshot: buildSnapshot(),
      ),
    );

    return slot;
  }

  Future<void> setReady(String playerId, bool isReady) async {
    if (isReady) {
      _readyPlayers.add(playerId);
    } else {
      _readyPlayers.remove(playerId);
    }

    _broadcastRaw(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        playerReadyChanged: pb.PlayerReadyChanged(
          playerId: playerId,
          ready: isReady,
        ),
      ),
    );

    if (_slots.length >= 2 && _readyPlayers.length == _slots.length) {
      _startGame();
    }
  }

  Future<void> submitWord(String playerId, String word) async {
    final engine = _engine;
    if (engine == null) return;
    if (engine.state.phase != GamePhase.inTurn) return;
    await engine.submitWord(playerId, word);
  }

  Future<void> leaveVoluntarily(String playerId) async {
    _broadcastRaw(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        playerLeft: pb.PlayerLeft(
          playerId: playerId,
          reason: pb.PlayerLeftReason.PLAYER_LEFT_REASON_VOLUNTARY,
        ),
      ),
    );

    _clients.remove(playerId);
    _slots.remove(playerId);
    _readyPlayers.remove(playerId);
    _identities.remove(playerId);

    final engine = _engine;
    if (engine != null) {
      unawaited(engine.leave(playerId));
    }
  }

  void disconnect(String playerId) {
    _clients.remove(playerId);
    final slot = _slots[playerId];
    if (slot != null) slot.isConnected = false;

    final ds = _DisconnectedSlot(
      playerId: playerId,
      disconnectedAt: DateTime.now(),
    );
    ds.graceTimer = Timer(_gracePeriod, () => _forfeit(playerId));
    _disconnected[playerId] = ds;
  }

  void _forfeit(String playerId) {
    _disconnected.remove(playerId);
    _slots.remove(playerId);
    _readyPlayers.remove(playerId);
    _identities.remove(playerId);

    _broadcastRaw(
      pb.ServerEvent(
        eventId: fixnum.Int64(_nextEventId++),
        roomId: room.roomId,
        emittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        playerLeft: pb.PlayerLeft(
          playerId: playerId,
          reason: pb.PlayerLeftReason.PLAYER_LEFT_REASON_GRACE_EXPIRED,
        ),
      ),
    );

    final engine = _engine;
    if (engine != null) {
      unawaited(engine.leave(playerId));
    }
  }

  void _startGame() {
    final players = _slots.values
        .map((s) => Player(id: s.playerId, nickname: s.nickname))
        .toList();

    final engine = GameEngine.create(
      settings: room.settings,
      players: players,
      dictionary: _dictionary,
      clock: _clock,
    );
    _engine = engine;
    _engineSub = engine.events.listen(_onGameEvent);
    room.status = RoomStatus.inProgress;

    for (final playerId in List.of(_readyPlayers)) {
      unawaited(engine.markReady(playerId));
    }
  }

  void _onGameEvent(GameEvent event) {
    if (event is WordAccepted) {
      _wordHistory.add(
        pb.WordEntry(
          playerId: event.playerId,
          word: event.word,
          submittedAt: fixnum.Int64(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    }

    final engine = _engine;
    final proto = _eventToProto.convert(
      event,
      eventId: _nextEventId++,
      roomId: room.roomId,
      emittedAt: DateTime.now().millisecondsSinceEpoch,
      players: engine?.state.players ?? [],
      currentTurn: engine?.state.currentTurn,
    );
    if (proto == null) return;

    _broadcast(proto);
  }

  void _broadcast(pb.ServerEvent event) {
    for (final ctrl in List.of(_clients.values)) {
      if (!ctrl.isClosed) {
        unawaited(Future(() => ctrl.add(event)));
      }
    }
  }

  void _broadcastRaw(pb.ServerEvent event) {
    for (final ctrl in List.of(_clients.values)) {
      if (!ctrl.isClosed) {
        ctrl.add(event);
      }
    }
  }

  pb.RoomSnapshot buildSnapshot() {
    final engine = _engine;
    return pb.RoomSnapshot(
      room: _buildRoomProto(engine?.state),
      currentTurn: engine?.state.currentTurn != null
          ? _eventToProto.turnToProto(engine!.state.currentTurn!)
          : null,
      wordHistory: _wordHistory,
      lastEventId: fixnum.Int64(_nextEventId - 1),
    );
  }

  pb.Room _buildRoomProto(GameState? gs) {
    final players = gs != null
        ? gs.players.map((p) {
            final slot = _slots[p.id];
            return _eventToProto.playerToProto(p)
              ..isConnected = slot?.isConnected ?? false;
          }).toList()
        : _buildLobbyPlayers();

    return pb.Room(
      roomId: room.roomId,
      hostPlayerId: room.hostPlayerId,
      settings: _settingsToProto(room.settings),
      status: _roomStatusToProto(room.status),
      players: players,
      createdAt: fixnum.Int64(room.createdAt.millisecondsSinceEpoch),
    );
  }

  List<pb.Player> _buildLobbyPlayers() {
    return _slots.values
        .map(
          (s) => pb.Player(
            playerId: s.playerId,
            nickname: s.nickname,
            score: 0,
            isAlive: true,
            isReady: _readyPlayers.contains(s.playerId),
            isConnected: s.isConnected,
            consecutiveFailures: 0,
          ),
        )
        .toList();
  }

  pb.GameSettings _settingsToProto(GameSettings s) => pb.GameSettings(
    turnTimeLimitMs: s.turnTimeLimit * 1000,
    minWordLength: s.minWordLength,
    allowDuim: s.allowDuim,
    maxConsecutiveFailures: s.maxConsecutiveFailures,
    eliminationOnTimeout: s.eliminationOnTimeout,
    maxPlayers: 8,
  );

  pb.RoomStatus _roomStatusToProto(RoomStatus s) => switch (s) {
    RoomStatus.lobby => pb.RoomStatus.ROOM_STATUS_LOBBY,
    RoomStatus.inProgress => pb.RoomStatus.ROOM_STATUS_IN_PROGRESS,
    RoomStatus.finished => pb.RoomStatus.ROOM_STATUS_FINISHED,
  };

  bool get isEmpty => _clients.isEmpty && _disconnected.isEmpty;

  Future<void> dispose() async {
    await _engineSub?.cancel();
    for (final ds in _disconnected.values) {
      ds.graceTimer?.cancel();
    }
    for (final ctrl in _clients.values) {
      await ctrl.close();
    }
    await _engine?.dispose();
  }
}
