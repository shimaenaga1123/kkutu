import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_settings.freezed.dart';
part 'game_settings.g.dart';

@freezed
abstract class GameSettings with _$GameSettings {
  const GameSettings._();

  const factory GameSettings({
    @Default(30) int turnTimeLimit,
    @Default(2) int minWordLength,
    @Default(true) bool allowDuim,
    @Default(3) int maxConsecutiveFailures,
    @Default(true) bool eliminationOnTimeout,
  }) = _GameSettings;

  factory GameSettings.fromJson(Map<String, dynamic> json) =>
      _$GameSettingsFromJson(json);

  bool get isStrict => !allowDuim && eliminationOnTimeout;
}
