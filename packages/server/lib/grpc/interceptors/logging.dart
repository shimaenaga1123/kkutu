import 'dart:async';

import 'package:grpc/grpc.dart';

class LoggingInterceptor extends ServerInterceptor {
  @override
  Stream<R> intercept<Q, R>(
    ServiceCall call,
    ServiceMethod<Q, R> method,
    Stream<Q> requests,
    ServerStreamingInvoker<Q, R> invoker,
  ) {
    final name = '${method.name}';
    final peer = call.clientMetadata?[':authority'] ?? 'unknown';
    final sw = Stopwatch()..start();
    print('[grpc] --> $name peer=$peer');
    final stream = invoker(call, method, requests);
    return stream.transform(
      StreamTransformer.fromHandlers(
        handleError: (error, stack, sink) {
          sw.stop();
          print('[grpc] <-- $name ERROR ${sw.elapsedMilliseconds}ms $error');
          sink.addError(error, stack);
        },
        handleDone: (sink) {
          sw.stop();
          print('[grpc] <-- $name done ${sw.elapsedMilliseconds}ms');
          sink.close();
        },
        handleData: (data, sink) {
          sink.add(data);
        },
      ),
    );
  }
}
