import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_result.freezed.dart';

@freezed
sealed class GameResult with _$GameResult {
  const factory GameResult.lastSurvivor({
    required String winnerId,
    required String winnerNickname,
    required Map<String, int> finalScores,
  }) = LastSurvivor;

  const factory GameResult.surrender({
    required String surrenderedId,
    required String winnerId,
    required Map<String, int> finalScores,
  }) = Surrender;

  const factory GameResult.noMoreWords({
    required String winnerId,
    required Map<String, int> finalScores,
  }) = NoMoreWords;
}
