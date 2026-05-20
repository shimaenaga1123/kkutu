import 'dart:async';

import 'package:grpc/grpc.dart';

class ErrorInterceptor extends ServerInterceptor {
  @override
  Stream<R> intercept<Q, R>(
    ServiceCall call,
    ServiceMethod<Q, R> method,
    Stream<Q> requests,
    ServerStreamingInvoker<Q, R> invoker,
  ) {
    return invoker(call, method, requests).transform(
      StreamTransformer.fromHandlers(
        handleError: (error, stack, sink) {
          if (error is GrpcError) {
            sink.addError(error, stack);
            return;
          }
          print('[error] unhandled in ${method.name}: $error\n$stack');
          sink.addError(GrpcError.internal('Internal server error'), stack);
        },
        handleData: (data, sink) => sink.add(data),
        handleDone: (sink) => sink.close(),
      ),
    );
  }
}
