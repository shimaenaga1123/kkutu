import 'package:server/domain/events/game_event.dart';
import 'package:server/domain/models/game_result.dart';
import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/player.dart';
import 'package:server/engine/game_engine.dart';
import 'package:server/test_doubles/fake_clock.dart';
import 'package:server/test_doubles/fake_dictionary.dart';
import 'package:test/test.dart';

const _p1 = Player(id: 'p1', nickname: 'Alice');
const _p2 = Player(id: 'p2', nickname: 'Bob');

const _words = ['가나', '나다', '다가'];

void main() {
  late FakeClock clock;
  late FakeDictionary dict;
  late GameEngine engine;
  late List<GameEvent> events;

  setUp(() async {
    clock = FakeClock();
    dict = FakeDictionary.of(_words);
    engine = GameEngine.create(
      settings: const GameSettings(),
      players: [_p1, _p2],
      dictionary: dict,
      clock: clock,
    );
    events = [];
    engine.events.listen(events.add);
    await clock.flush();
  });

  tearDown(() async => engine.dispose());

  Future<void> startGame() async {
    await engine.markReady('p1');
    await engine.markReady('p2');
    await clock.flush();
  }

  Future<void> submit(String playerId, String word) async {
    await engine.submitWord(playerId, word);
    await clock.flush();
  }

  group('게임 시작', () {
    test('create 직후 GameCreated 이벤트 발행', () {
      expect(events.first, isA<GameCreated>());
    });

    test(
      '두 플레이어 모두 ready → PlayerReady×2, GameStarted, TurnStarted 순서',
      () async {
        await startGame();

        final types = events.map((e) => e.runtimeType).toList();
        expect(
          types,
          containsAllInOrder([
            GameCreated,
            PlayerReady,
            PlayerReady,
            GameStarted,
            TurnStarted,
          ]),
        );
        final turn = events.whereType<TurnStarted>().first;
        expect(turn.turn.playerId, 'p1');
        expect(turn.turn.requiredFirstChars, isEmpty);
      },
    );

    test('한 명만 ready여도 게임 시작 안 됨', () async {
      await engine.markReady('p1');
      await clock.flush();

      expect(events.whereType<GameStarted>(), isEmpty);
      expect(engine.state.currentTurn, isNull);
    });
  });

  group('이벤트 시퀀스', () {
    test('정상 한 턴: 올바른 단어 제출 → WordAccepted + TurnStarted(다음 플레이어)', () async {
      await startGame();
      await submit('p1', '가나');

      final afterStart = events.skipWhile((e) => e is! WordSubmitted).toList();
      expect(afterStart[0], isA<WordSubmitted>());
      expect((afterStart[0] as WordSubmitted).word, '가나');

      expect(afterStart[1], isA<WordAccepted>());
      final accepted = afterStart[1] as WordAccepted;
      expect(accepted.playerId, 'p1');
      expect(accepted.nextRequiredChars, {'나'});

      expect(afterStart[2], isA<TurnStarted>());
      expect((afterStart[2] as TurnStarted).turn.playerId, 'p2');
    });

    test('사전에 없는 단어 → WordRejected(notInDictionary), 턴 유지', () async {
      await startGame();
      await submit('p1', '없음');

      final rejected = events.whereType<WordRejected>().toList();
      expect(rejected.length, 1);
      expect(rejected[0].playerId, 'p1');
      expect(rejected[0].reason, RejectionReason.notInDictionary);
      expect(engine.state.currentTurn?.playerId, 'p1');
    });

    test('중복 단어 재제출 → WordRejected(duplicate)', () async {
      await startGame();
      await submit('p1', '가나');
      await submit('p2', '나다');
      await submit('p1', '다가');
      await submit('p2', '가나'); // '가'로 시작, usedWords에 이미 존재

      final rejected = events.whereType<WordRejected>().toList();
      expect(rejected.length, 1);
      expect(rejected[0].playerId, 'p2');
      expect(rejected[0].reason, RejectionReason.duplicate);
    });

    test(
      '타임아웃 → TurnTimedOut, PlayerEliminated, GameOver(LastSurvivor)',
      () async {
        await startGame();
        await clock.advance(const Duration(seconds: 31));
        await clock.flush();

        expect(events.whereType<TurnTimedOut>().single.playerId, 'p1');
        expect(
          events.whereType<PlayerEliminated>().single.reason,
          EliminationReason.timeout,
        );
        final over = events.whereType<GameOver>().single;
        expect((over.result as LastSurvivor).winnerId, 'p2');
      },
    );

    test(
      '진행 중 p1 퇴장 → PlayerEliminated(left), GameOver(LastSurvivor p2)',
      () async {
        await startGame();
        await engine.leave('p1');
        await clock.flush();

        expect(
          events.whereType<PlayerEliminated>().single.reason,
          EliminationReason.left,
        );
        final over = events.whereType<GameOver>().single;
        expect((over.result as LastSurvivor).winnerId, 'p2');
        expect(engine.state.isFinished, isTrue);
      },
    );

    test('비차례 플레이어(p2) 제출 → 이벤트 미발행, 턴 유지', () async {
      await startGame();
      final countBefore = events.length;

      await engine.submitWord('p2', '가나'); // p1 차례에 p2가 제출
      await clock.flush();

      expect(events.length, countBefore);
      expect(engine.state.currentTurn?.playerId, 'p1');
    });
  });
}
