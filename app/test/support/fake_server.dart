import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// The API as the tests answer it (D-56): an [HttpClientAdapter] that dio
/// uses instead of the network of the device, so no test opens a
/// connection.
///
/// It gives the answer the test set, records each request it got, and
/// counts the pieces of the answer that were read, so a test can see that
/// the client stopped reading a large answer.
final class FakeServer implements HttpClientAdapter {
  Future<ResponseBody> Function()? _answer;
  final _firstAnswers = <Future<ResponseBody> Function()>[];

  /// The URL of each request, oldest first.
  final List<Uri> requests = [];

  /// The last request, with its method, headers and body, or `null`.
  RequestOptions? lastRequest;

  /// How many pieces of the answer the client read.
  int piecesRead = 0;

  /// The server answers [status] with [json] encoded, and [headers].
  void answersJson(
    int status,
    Object? json, {
    Map<String, List<String>> headers = const {},
  }) => answersText(status, jsonEncode(json), headers: headers);

  /// The server answers the next request, before the answer the other
  /// methods set, with [status] and [json] encoded.
  void firstAnswersJson(int status, Object? json) => _firstAnswers.add(
    () async => ResponseBody.fromString(jsonEncode(json), status),
  );

  /// The server holds its answer, [status] with [json] encoded, until
  /// [release]: a request stays on its way meanwhile.
  void answersJsonLate(int status, Object? json) {
    final held = _held = Completer<void>();
    _answer = () async {
      await held.future;
      return ResponseBody.fromString(jsonEncode(json), status);
    };
  }

  Completer<void>? _held;

  /// Lets the answer of [answersJsonLate] go.
  void release() => _held?.complete();

  /// The server answers [status] with [text], and [headers].
  void answersText(
    int status,
    String text, {
    Map<String, List<String>> headers = const {},
  }) =>
      _answer = () async =>
          ResponseBody.fromString(text, status, headers: headers);

  /// The server answers 200 with [pieces] pieces of 1 MiB each, declaring
  /// their length in `content-length` only if [declared].
  void answersMiB(int pieces, {required bool declared}) => _answer = () async =>
      ResponseBody(
        _pieces(pieces),
        200,
        headers: {
          if (declared) 'content-length': ['${pieces * _mib}'],
        },
      );

  /// The request fails the way dio reports [failure].
  void fails(DioExceptionType failure) =>
      _answer = () async =>
          throw DioException(requestOptions: RequestOptions(), type: failure);

  /// The request fails with [error], as the network of the device throws
  /// it (dio wraps what is not a [DioException]).
  void failsWith(Object error) => _answer = () async => throw error;

  /// The server answers 200 and then never sends the body.
  void stallsTheBody() =>
      _answer = () async =>
          ResponseBody(StreamController<Uint8List>().stream, 200);

  /// The server never answers.
  void neverAnswers() => _answer = () => Completer<ResponseBody>().future;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options.uri);
    lastRequest = options;
    final answer = _firstAnswers.isNotEmpty
        ? _firstAnswers.removeAt(0)
        : _answer ?? (throw StateError('no given… set an answer'));
    return answer();
  }

  @override
  void close({bool force = false}) {}

  static const _mib = 1024 * 1024;

  Stream<Uint8List> _pieces(int count) async* {
    for (var i = 0; i < count; i++) {
      // A turn of the event loop between pieces, as the network gives them.
      await Future<void>.delayed(Duration.zero);
      piecesRead++;
      yield Uint8List(_mib);
    }
  }
}
