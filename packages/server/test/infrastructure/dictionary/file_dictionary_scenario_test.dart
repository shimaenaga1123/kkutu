library;

import 'package:server/domain/events/game_event.dart';
import 'package:server/domain/models/game_result.dart';
import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/player.dart';
import 'package:server/engine/game_engine.dart';
import 'package:server/infrastructure/dictionary/file_dictionary.dart';
import 'package:server/infrastructure/dictionary/word_list_loader.dart';
import 'package:server/test_doubles/fake_clock.dart';
import 'package:test/test.dart';

void main() {
  test('FileDictionary: 2인 3턴 후 p2 타임아웃 → p1 최후 생존자', () async {
    const p1 = Player(id: 'p1', nickname: 'Alice');
    const p2 = Player(id: 'p2', nickname: 'Bob');

    final clock = FakeClock();
    final dict = await FileDictionary.build(
      source: const StringSource('가나\n나다\n다가'),
    );

    final engine = GameEngine.create(
      settings: const GameSettings(
        turnTimeLimit: 30,
        eliminationOnTimeout: true,
      ),
      players: [p1, p2],
      dictionary: dict,
      clock: clock,
    );

    final events = <GameEvent>[];
    engine.events.listen(events.add);
    await clock.flush();

    await engine.markReady('p1');
    await engine.markReady('p2');

    await engine.submitWord('p1', '가나');
    await engine.submitWord('p2', '나다');
    await engine.submitWord('p1', '다가');

    await clock.advance(const Duration(seconds: 31));
    await clock.flush();

    await engine.dispose();

    final types = events.map((e) => e.runtimeType).toList();
    expect(
      types,
      equals([
        GameCreated,
        PlayerReady,
        PlayerReady,
        GameStarted,
        TurnStarted,
        WordSubmitted,
        WordAccepted,
        TurnStarted,
        WordSubmitted,
        WordAccepted,
        TurnStarted,
        WordSubmitted,
        WordAccepted,
        TurnStarted,
        TurnTimedOut,
        PlayerEliminated,
        GameOver,
      ]),
    );

    final over = events.last as GameOver;
    expect(over.result, isA<LastSurvivor>());
    final survivor = over.result as LastSurvivor;
    expect(survivor.winnerId, 'p1');
    expect(survivor.winnerNickname, 'Alice');

    expect(engine.state.isFinished, isTrue);
    expect(engine.state.usedWords, {'가나', '나다', '다가'});
  });
}
