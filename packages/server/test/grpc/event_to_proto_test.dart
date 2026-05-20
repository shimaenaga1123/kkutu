import 'package:shared/generated/game.pb.dart' as pb;
import 'package:server/domain/events/game_event.dart';
import 'package:server/domain/models/game_result.dart';
import 'package:server/domain/models/game_settings.dart';
import 'package:server/domain/models/player.dart';
import 'package:server/domain/models/turn.dart';
import 'package:server/grpc/mappers/event_to_proto.dart';
import 'package:test/test.dart';

void main() {
  late EventToProto mapper;
  late List<Player> players;
  late Turn fakeTurn;

  setUp(() {
    mapper = EventToProto();
    players = [
      const Player(id: 'p1', nickname: 'Alice', score: 5),
      const Player(id: 'p2', nickname: 'Bob', score: 3),
    ];
    fakeTurn = Turn.start(
      turnNumber: 1,
      playerId: 'p1',
      requiredFirstChars: {'사'},
      timeLimit: 30,
      now: DateTime(2025),
    );
  });

  pb.ServerEvent? convert(GameEvent event, {Turn? turn}) => mapper.convert(
    event,
    eventId: 42,
    roomId: 'room1',
    emittedAt: 1000,
    players: players,
    currentTurn: turn ?? fakeTurn,
  );

  group('무시 이벤트', () {
    test('GameCreated는 null 반환', () {
      expect(
        convert(GameCreated(settings: const GameSettings(), players: players)),
        isNull,
      );
    });

    test('WordSubmitted는 null 반환', () {
      expect(convert(WordSubmitted(playerId: 'p1', word: '사과')), isNull);
    });

    test('PlayerReady는 null 반환', () {
      expect(convert(PlayerReady(playerId: 'p1')), isNull);
    });
  });

  group('메타 필드', () {
    test('eventId, roomId, emittedAt 채워짐', () {
      final result = convert(TurnStarted(turn: fakeTurn))!;
      expect(result.eventId.toInt(), equals(42));
      expect(result.roomId, equals('room1'));
      expect(result.emittedAt.toInt(), equals(1000));
    });
  });

  group('GameStarted', () {
    test('firstTurn과 playerOrder 포함', () {
      final event = GameStarted(firstTurn: fakeTurn);
      final result = convert(event)!;
      expect(result.hasGameStarted(), isTrue);
      expect(result.gameStarted.playerOrder, containsAll(['p1', 'p2']));
      expect(result.gameStarted.firstTurn.playerId, equals('p1'));
    });
  });

  group('TurnStarted', () {
    test('turn 필드가 올바르게 매핑됨', () {
      final result = convert(TurnStarted(turn: fakeTurn))!;
      expect(result.hasTurnStarted(), isTrue);
      final t = result.turnStarted.turn;
      expect(t.turnNumber, equals(1));
      expect(t.playerId, equals('p1'));
      expect(t.requiredFirstChars, contains('사'));
      expect(t.timeLimitMs, equals(30000));
    });
  });

  group('WordAccepted', () {
    test('nextRequiredChars와 newScore 포함', () {
      final event = WordAccepted(
        playerId: 'p1',
        word: '사과',
        nextRequiredChars: {'과'},
      );
      final result = convert(event)!;
      expect(result.hasWordAccepted(), isTrue);
      final wa = result.wordAccepted;
      expect(wa.playerId, equals('p1'));
      expect(wa.word, equals('사과'));
      expect(wa.nextRequiredChars, contains('과'));
      expect(wa.newScore, equals(5));
    });
  });

  group('WordRejected', () {
    test('모든 RejectionReason 매핑', () {
      for (final reason in RejectionReason.values) {
        final event = WordRejected(playerId: 'p1', word: '사과', reason: reason);
        final result = convert(event)!;
        expect(result.hasWordRejected(), isTrue);
        expect(
          result.wordRejected.reason,
          isNot(pb.WordRejectReason.WORD_REJECT_REASON_UNSPECIFIED),
        );
      }
    });

    test('expectedChars는 currentTurn의 requiredFirstChars', () {
      final event = WordRejected(
        playerId: 'p1',
        word: '고구마',
        reason: RejectionReason.chainMismatch,
      );
      final result = convert(event, turn: fakeTurn)!;
      expect(result.wordRejected.expectedChars, contains('사'));
    });
  });

  group('TurnTimedOut', () {
    test('playerId와 turnNumber 포함', () {
      final event = TurnTimedOut(playerId: 'p1');
      final result = convert(event, turn: fakeTurn)!;
      expect(result.hasTurnTimedOut(), isTrue);
      expect(result.turnTimedOut.playerId, equals('p1'));
      expect(result.turnTimedOut.turnNumber, equals(1));
    });
  });

  group('PlayerEliminated', () {
    test('모든 EliminationReason 매핑', () {
      for (final reason in EliminationReason.values) {
        final event = PlayerEliminated(playerId: 'p1', reason: reason);
        final result = convert(event)!;
        expect(result.hasPlayerEliminated(), isTrue);
        expect(
          result.playerEliminated.reason,
          isNot(pb.EliminationReason.ELIMINATION_REASON_UNSPECIFIED),
        );
      }
    });
  });

  group('GameOver', () {
    test('LastSurvivor → LAST_SURVIVOR + finalScores', () {
      final event = GameOver(
        result: GameResult.lastSurvivor(
          winnerId: 'p1',
          winnerNickname: 'Alice',
          finalScores: {'p1': 10, 'p2': 3},
        ),
      );
      final result = convert(event)!;
      expect(result.hasGameOver(), isTrue);
      final go = result.gameOver;
      expect(go.winnerPlayerId, equals('p1'));
      expect(
        go.reason,
        equals(pb.GameOverReason.GAME_OVER_REASON_LAST_SURVIVOR),
      );
      final winner = go.finalScores.firstWhere((s) => s.playerId == 'p1');
      expect(winner.isWinner, isTrue);
      expect(winner.score, equals(10));
    });

    test('Surrender → ALL_FORFEITED', () {
      final event = GameOver(
        result: GameResult.surrender(
          surrenderedId: 'p2',
          winnerId: 'p1',
          finalScores: {'p1': 5, 'p2': 0},
        ),
      );
      final result = convert(event)!;
      expect(
        result.gameOver.reason,
        equals(pb.GameOverReason.GAME_OVER_REASON_ALL_FORFEITED),
      );
    });
  });

  group('turnToProto', () {
    test('DateTime을 Int64 milliseconds로 변환', () {
      final proto = mapper.turnToProto(fakeTurn);
      expect(
        proto.startedAt.toInt(),
        equals(fakeTurn.startedAt.millisecondsSinceEpoch),
      );
      expect(
        proto.deadline.toInt(),
        equals(fakeTurn.deadline.millisecondsSinceEpoch),
      );
    });
  });
}
