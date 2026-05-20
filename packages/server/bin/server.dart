import 'dart:io';

import 'package:grpc/grpc.dart';
import 'package:server/grpc/game_service_impl.dart';
import 'package:server/grpc/interceptors/error.dart';
import 'package:server/grpc/interceptors/logging.dart';
import 'package:server/infrastructure/clock/system_clock.dart';
import 'package:server/infrastructure/dictionary/dictionary_bootstrap.dart';
import 'package:server/rooms/identity.dart';
import 'package:server/rooms/room_registry.dart';

String _findPackageRoot() {
  var dir = Directory.current;
  while (true) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync()) {
      final content = pubspec.readAsStringSync();
      if (content.contains('name: server')) return dir.path;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return Platform.script.resolve('..').toFilePath();
}

Future<void> main() async {
  final packageRoot = _findPackageRoot();
  final assetsBase = '$packageRoot/assets/wordlists';

  final nounPath = '$assetsBase/ko_nouns.txt';
  final allowPath = '$assetsBase/custom_allow.txt';

  final dictionary = await DictionaryBootstrap.load(
    wordlistPaths: [nounPath, allowPath],
    log: print,
  );

  final clock = const SystemClock();
  final identities = IdentityService();
  final registry = RoomRegistry(dictionary: dictionary, clock: clock);

  final server = Server.create(
    services: [GameServiceImpl(registry: registry, identities: identities)],
    serverInterceptors: [LoggingInterceptor(), ErrorInterceptor()],
  );

  await server.serve(port: 50051);
  print('Server listening on port ${server.port}');

  ProcessSignal.sigint.watch().listen((_) async {
    print('Shutting down...');
    await server.shutdown();
    exit(0);
  });
}
