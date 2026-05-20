import 'package:shared/generated/game.pb.dart' as pb;

class ProtoToCommand {
  bool? toReady(pb.Ready msg) => msg.ready;

  String? toWord(pb.SubmitWord msg) => msg.word.isEmpty ? null : msg.word;
}
