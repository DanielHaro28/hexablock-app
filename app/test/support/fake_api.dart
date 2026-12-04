import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The API, as an adapter of dio that answers what the test says and keeps
/// the last request (D-56): no test touches the network.
final class FakeApi implements HttpClientAdapter {
  /// What the API answers to a request, if it does not fail.
  ResponseBody Function(RequestOptions request)? answer;

  /// What the connection throws instead of answering.
  Object Function(RequestOptions request)? failure;

  /// The last request the app sent, or `null`.
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    if (failure case final failure?) throw failure(options);
    final answer = this.answer ?? fail('Say what the API answers');
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}
