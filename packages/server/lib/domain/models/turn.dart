import 'package:freezed_annotation/freezed_annotation.dart';
part 'turn.freezed.dart';

@freezed
abstract class Turn with _$Turn {
  const Turn._();

  const factory Turn({
    required int turnNumber,
    required String playerId,
    required Set<String> requiredFirstChars,
    required DateTime startedAt,
    required int timeLimit,
    required DateTime deadline,
  }) = _Turn;

  bool get isExpired => DateTime.now().isAfter(deadline);

  Duration get remaining {
    final diff = deadline.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool isValidFirstChar(String char) => requiredFirstChars.contains(char);

  factory Turn.start({
    required int turnNumber,
    required String playerId,
    required Set<String> requiredFirstChars,
    required int timeLimit,
    required DateTime now,
  }) {
    return Turn(
      turnNumber: turnNumber,
      playerId: playerId,
      requiredFirstChars: requiredFirstChars,
      startedAt: now,
      timeLimit: timeLimit,
      deadline: now.add(Duration(seconds: timeLimit)),
    );
  }
}
