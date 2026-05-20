import '../domain/models/game_settings.dart';

enum RoomStatus { lobby, inProgress, finished }

class RoomInfo {
  final String roomId;
  final String hostPlayerId;
  final GameSettings settings;
  final DateTime createdAt;
  RoomStatus status;

  RoomInfo({
    required this.roomId,
    required this.hostPlayerId,
    required this.settings,
    required this.createdAt,
    this.status = RoomStatus.lobby,
  });
}
