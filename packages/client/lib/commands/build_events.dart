sealed class Command {}

final class JoinCmd extends Command {
  final String roomId;
  final String nickname;
  final String? sessionToken;
  JoinCmd(this.roomId, this.nickname, {this.sessionToken});
}

final class ReadyCmd extends Command {
  final bool isReady;
  ReadyCmd({this.isReady = true});
}

final class SubmitCmd extends Command {
  final String word;
  SubmitCmd(this.word);
}

final class LeaveCmd extends Command {}

final class UnknownCmd extends Command {
  final String input;
  UnknownCmd(this.input);
}

Command parseInput(String line) {
  final parts = line.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return UnknownCmd(line);

  switch (parts.first.toLowerCase()) {
    case 'ready':
      return ReadyCmd(isReady: true);
    case 'unready':
      return ReadyCmd(isReady: false);
    case 'word':
      if (parts.length < 2) return UnknownCmd(line);
      return SubmitCmd(parts.sublist(1).join(''));
    case 'leave':
    case 'quit':
    case 'exit':
      return LeaveCmd();
    default:
      if (parts.length == 1 && _looksLikeKorean(parts.first)) {
        return SubmitCmd(parts.first);
      }
      return UnknownCmd(line);
  }
}

bool _looksLikeKorean(String s) {
  return s.runes.any((r) => r >= 0xAC00 && r <= 0xD7A3);
}
