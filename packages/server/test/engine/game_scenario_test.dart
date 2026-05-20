/// 복합 시나리오 테스트 (가장 얇은 층)
///
/// 2인 게임에서 여러 턴이 교대로 진행된 뒤 한 플레이어가 타임아웃으로 탈락해
/// 게임이 종료되는 전체 흐름을 이벤트 시퀀스로 검증한다.
library;

import 'package:server/domain/events/game_event.dart';
import 'package:server/domain/models/game_result.dart';
import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/player.dart';
import 'package:server/engine/game_engine.dart';
import 'package:server/test_doubles/fake_clock.dart';
import 'package:server/test_doubles/fake_dictionary.dart';
import 'package:test/test.dart';

void main() {
  // ─── 시나리오: 3턴 진행 후 타임아웃으로 게임 종료 ─────────────────────────
  //
  // 단어 체인:  가나(p1) → 나다(p2) → 다가(p1) → [p2 타임아웃]
  // 기대 결과: LastSurvivor(winner=p1)
  test('2인 3턴 진행 후 p2 타임아웃 → p1 최후 생존자', () async {
    const p1 = Player(id: 'p1', nickname: 'Alice');
    const p2 = Player(id: 'p2', nickname: 'Bob');

    final clock = FakeClock();
    final dict = FakeDictionary.of(['가나', '나다', '다가']);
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
    await clock.flush(); // GameCreated

    // ── 게임 시작 ──
    await engine.markReady('p1');
    await engine.markReady('p2');

    // ── 3턴 교대 진행 ──
    await engine.submitWord('p1', '가나'); // turn 1 → p2
    await engine.submitWord('p2', '나다'); // turn 2 → p1
    await engine.submitWord('p1', '다가'); // turn 3 → p2

    // ── p2 타임아웃 ──
    await clock.advance(const Duration(seconds: 31));
    await clock.flush();

    await engine.dispose();

    // ── 이벤트 타입 순서 검증 ──
    final types = events.map((e) => e.runtimeType).toList();
    expect(
      types,
      equals([
        GameCreated,
        PlayerReady, // p1
        PlayerReady, // p2
        GameStarted,
        TurnStarted, // turn 1, p1
        WordSubmitted, WordAccepted, TurnStarted, // 가나 accepted, turn 2 p2
        WordSubmitted, WordAccepted, TurnStarted, // 나다 accepted, turn 3 p1
        WordSubmitted, WordAccepted, TurnStarted, // 다가 accepted, turn 4 p2
        TurnTimedOut,
        PlayerEliminated,
        GameOver,
      ]),
    );

    // ── 세부 이벤트 내용 검증 ──
    expect((events[1] as PlayerReady).playerId, 'p1');
    expect((events[2] as PlayerReady).playerId, 'p2');

    final turn1 = (events[4] as TurnStarted).turn;
    expect(turn1.playerId, 'p1');
    expect(turn1.requiredFirstChars, isEmpty);

    final accepted1 = events[6] as WordAccepted;
    expect(accepted1.playerId, 'p1');
    expect(accepted1.word, '가나');
    expect(accepted1.nextRequiredChars, {'나'});

    final turn2 = (events[7] as TurnStarted).turn;
    expect(turn2.playerId, 'p2');
    expect(turn2.requiredFirstChars, {'나'});

    final accepted2 = events[9] as WordAccepted;
    expect(accepted2.playerId, 'p2');
    expect(accepted2.nextRequiredChars, {'다'});

    final turn4 = (events[13] as TurnStarted).turn;
    expect(turn4.playerId, 'p2');
    expect(turn4.requiredFirstChars, {'가'});

    final timedOut = events[14] as TurnTimedOut;
    expect(timedOut.playerId, 'p2');

    final eliminated = events[15] as PlayerEliminated;
    expect(eliminated.playerId, 'p2');
    expect(eliminated.reason, EliminationReason.timeout);

    final over = events[16] as GameOver;
    expect(over.result, isA<LastSurvivor>());
    final survivor = over.result as LastSurvivor;
    expect(survivor.winnerId, 'p1');
    expect(survivor.winnerNickname, 'Alice');
    expect(survivor.finalScores.keys, containsAll(['p1', 'p2']));

    // ── 최종 상태 검증 ──
    expect(engine.state.isFinished, isTrue);
    expect(engine.state.usedWords, {'가나', '나다', '다가'});
  });
}
