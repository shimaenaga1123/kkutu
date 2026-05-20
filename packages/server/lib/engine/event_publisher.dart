import 'dart:async';

import '../domain/events/game_event.dart';

class EventPublisher {
  final StreamController<GameEvent> _controller =
      StreamController<GameEvent>.broadcast();

  Stream<GameEvent> get stream => _controller.stream;

  bool get isClosed => _controller.isClosed;

  void publish(GameEvent event) {
    if (_controller.isClosed) return;
    _controller.add(event);
  }

  Future<void> dispose() async {
    if (_controller.isClosed) return;
    await _controller.close();
  }
}
