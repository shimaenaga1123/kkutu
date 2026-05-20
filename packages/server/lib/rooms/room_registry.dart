import 'dart:math';

import '../domain/models/game_settings.dart';
import '../domain/ports/clock_port.dart';
import '../domain/ports/dictionary_port.dart';
import 'identity.dart';
import 'room.dart';
import 'session.dart';

class RoomRegistry {
  final DictionaryPort _dictionary;
  final ClockPort _clock;
  final _sessions = <String, Session>{};
  final _rng = Random.secure();

  RoomRegistry({required DictionaryPort dictionary, required ClockPort clock})
    : _dictionary = dictionary,
      _clock = clock;

  (Session, String) createRoom(
    GameSettings settings,
    IdentityService identities,
  ) {
    final roomId = _generateId();
    final room = RoomInfo(
      roomId: roomId,
      hostPlayerId: '',
      settings: settings,
      createdAt: DateTime.now(),
    );
    final session = Session(
      room: room,
      dictionary: _dictionary,
      clock: _clock,
      identities: identities,
    );
    _sessions[roomId] = session;
    return (session, roomId);
  }

  Session? find(String roomId) => _sessions[roomId];

  List<(String, Session)> all() =>
      _sessions.entries.map((e) => (e.key, e.value)).toList();

  void reap() {
    _sessions.removeWhere(
      (_, s) => s.isEmpty && s.room.status == RoomStatus.finished,
    );
  }

  String _generateId() {
    final bytes = List.generate(8, (_) => _rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
