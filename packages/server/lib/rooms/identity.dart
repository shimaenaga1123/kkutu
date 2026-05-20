import 'dart:math';

class PlayerSlot {
  final String playerId;
  final String nickname;
  final String sessionToken;
  bool isConnected;

  PlayerSlot({
    required this.playerId,
    required this.nickname,
    required this.sessionToken,
    this.isConnected = true,
  });
}

class IdentityService {
  final _slots = <String, PlayerSlot>{};
  final _tokenToId = <String, String>{};
  final _rng = Random.secure();

  String _generate() {
    final bytes = List.generate(16, (_) => _rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  PlayerSlot issue(String nickname) {
    final playerId = 'p_${_generate()}';
    final token = 't_${_generate()}';
    final slot = PlayerSlot(
      playerId: playerId,
      nickname: nickname,
      sessionToken: token,
    );
    _slots[playerId] = slot;
    _tokenToId[token] = playerId;
    return slot;
  }

  PlayerSlot? findByToken(String token) {
    final id = _tokenToId[token];
    if (id == null) return null;
    return _slots[id];
  }

  void remove(String playerId) {
    final slot = _slots.remove(playerId);
    if (slot != null) _tokenToId.remove(slot.sessionToken);
  }
}
