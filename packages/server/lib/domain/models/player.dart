import 'package:freezed_annotation/freezed_annotation.dart';

part 'player.freezed.dart';

@freezed
abstract class Player with _$Player {
  const factory Player({
    required String id,
    required String nickname,
    @Default(0) int score,
    @Default(true) bool isAlive,
    @Default(false) bool isReady,
    @Default(0) int consecutiveFailures,
  }) = _Player;
}
