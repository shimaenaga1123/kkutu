import '../domain/models/game_settings.dart';
import '../domain/models/game_state.dart';
import '../domain/ports/clock_port.dart';
import '../domain/ports/dictionary_port.dart';
import '../domain/rules/word_validator.dart';
import 'event_publisher.dart';
import 'state_machine.dart';
import 'timeout_scheduler.dart';
import 'turn_manager.dart';

class EngineContext {
  final GameSettings settings;
  final ClockPort clock;
  final DictionaryPort dictionary;
  final WordValidator validator;
  final StateMachine stateMachine;
  final TurnManager turnManager;
  final TimeoutScheduler timeoutScheduler;
  final EventPublisher eventPublisher;

  GameState _state;
  int _submissionToken = 0;

  EngineContext({
    required this.settings,
    required this.clock,
    required this.dictionary,
    required this.validator,
    required this.stateMachine,
    required this.turnManager,
    required this.timeoutScheduler,
    required this.eventPublisher,
    required GameState initialState,
  }) : _state = initialState;

  GameState get state => _state;

  void setState(GameState next) {
    stateMachine.assertTransition(_state.phase, next.phase);
    _state = next;
  }

  int beginSubmission() => ++_submissionToken;

  bool isSubmissionAlive(int token) => token == _submissionToken;

  void invalidateSubmissions() {
    _submissionToken++;
  }
}
