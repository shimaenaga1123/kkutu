import 'dart:async';

import '../domain/events/game_event.dart';
import '../domain/models/game_settings.dart';
import '../domain/models/game_state.dart';
import '../domain/models/player.dart';
import '../domain/ports/clock_port.dart';
import '../domain/ports/dictionary_port.dart';
import '../domain/rules/word_validator.dart';
import 'engine_context.dart';
import 'event_publisher.dart';
import 'handlers/leave_handler.dart';
import 'handlers/ready_handler.dart';
import 'handlers/submit_word_handler.dart';
import 'handlers/timeout_handler.dart';
import 'state_machine.dart';
import 'timeout_scheduler.dart';
import 'turn_manager.dart';

class GameEngine {
  final EngineContext _ctx;
  final ReadyHandler _ready;
  final SubmitWordHandler _submit;
  final LeaveHandler _leave;

  GameEngine._(this._ctx, this._ready, this._submit, this._leave);

  factory GameEngine.create({
    required GameSettings settings,
    required List<Player> players,
    required DictionaryPort dictionary,
    required ClockPort clock,
    WordValidator? validator,
  }) {
    final publisher = EventPublisher();
    final stateMachine = StateMachine();
    final turnManager = TurnManager(settings: settings, clock: clock);
    final scheduler = TimeoutScheduler(clock: clock);

    final initialState = GameState.initial().copyWith(players: players);

    final ctx = EngineContext(
      settings: settings,
      clock: clock,
      dictionary: dictionary,
      validator: validator ?? WordValidator(dictionary: dictionary),
      stateMachine: stateMachine,
      turnManager: turnManager,
      timeoutScheduler: scheduler,
      eventPublisher: publisher,
      initialState: initialState,
    );

    final timeoutHandler = TimeoutHandler(ctx);
    scheduler.onTimeout = timeoutHandler.handle;

    scheduleMicrotask(() {
      publisher.publish(GameCreated(settings: settings, players: players));
    });

    return GameEngine._(
      ctx,
      ReadyHandler(ctx),
      SubmitWordHandler(ctx),
      LeaveHandler(ctx),
    );
  }

  Stream<GameEvent> get events => _ctx.eventPublisher.stream;

  GameState get state => _ctx.state;

  Future<void> markReady(String playerId) => _ready.handle(playerId);

  Future<void> submitWord(String playerId, String word) =>
      _submit.handle(playerId, word);

  Future<void> leave(String playerId) => _leave.handle(playerId);

  Future<void> dispose() async {
    await _ctx.timeoutScheduler.dispose();
    await _ctx.eventPublisher.dispose();
  }
}
