import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/gateways/api_client.dart';

/// The [ApiClient] of the app: dio wrapped in an Adapter (ADR-001, D-203),
/// so no gateway knows dio.
///
/// It only speaks HTTPS to the base URL it was built with and follows no
/// redirect (SEC-MOB-03). Every request has time limits ([connectTimeout],
/// [receiveTimeout] without receiving data, and [deadline] for the whole
/// request, so a slow trickle of data cannot hold it either; its timer is
/// cancelled as soon as the answer comes) and reads at most [maxBytes]
/// of the answer, so a broken or hostile server cannot hold the app nor
/// fill its memory. Every error becomes the `AppException` that [ApiClient]
/// lists (ARQ-03 §2, D-204); the text of a Problem Details is never read,
/// only its `code` and `errors` (D-51).
///
/// It sends no credentials yet: the login (API-01, API-02) adds them here,
/// so the gateways stay as they are.
final class DioApiClient implements ApiClient {
  /// A client of the API at [baseUrl], an absolute `https` URL without user,
  /// path, query nor fragment (or this throws an [ArgumentError]). [adapter]
  /// replaces the network of the device and [deadline] the longest a whole
  /// request may take ([maxDuration]), for the tests.
  DioApiClient(
    String baseUrl, {
    HttpClientAdapter? adapter,
    this.deadline = maxDuration,
  }) : _dio = Dio(
         BaseOptions(
           baseUrl: _checkedBaseUrl(baseUrl),
           connectTimeout: connectTimeout,
           sendTimeout: connectTimeout,
           receiveTimeout: receiveTimeout,
           followRedirects: false,
           maxRedirects: 0,
           responseType: ResponseType.stream,
           // Every status is read here and becomes its exception.
           validateStatus: (_) => true,
           headers: {'accept': 'application/json'},
         ),
       ) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  /// The longest wait to connect or to send the request.
  static const connectTimeout = Duration(seconds: 10);

  /// The longest wait without receiving data: before the first byte of the
  /// answer and between two pieces of it (dio 5 restarts it with each one).
  static const receiveTimeout = Duration(seconds: 15);

  /// The longest a whole request may take, answer included: it stops a
  /// server that sends a little data every few seconds.
  static const maxDuration = Duration(seconds: 30);

  /// The longest a whole request of this client may take.
  final Duration deadline;

  /// The largest answer read: 4 MiB. A full page of the largest levels the
  /// contract allows (`level.schema.json`, Hexa Sort) takes about 1.46 MiB.
  static const maxBytes = 4 * 1024 * 1024;

  /// The longest wait read from `Retry-After`: a day, so a huge number
  /// never overflows a [Duration]; the retries give up long before (D-182).
  static const maxRetryAfter = Duration(days: 1);

  final Dio _dio;

  // The limits of `code`, `errors` and `pointer` in
  // `docs/contracts/schemas/problem.schema.json` (D-51).
  static final _code = RegExp(r'^[a-z][a-z0-9-]{0,39}$');
  static final _pointer = RegExp(r'^(/[^/]*)*$');
  static const _maxErrors = 50, _maxPointer = 200;

  /// Closes the connections the client keeps open.
  void close() => _dio.close(force: true);

  @override
  Future<Object?> getJson(
    String path, {
    Map<String, String> query = const {},
  }) async {
    _checkPath(path);
    final cancel = CancelToken();
    try {
      // `timeout` cancels its timer when the answer comes first, so no
      // timer outlives the request.
      return await _get(path, query, cancel).timeout(
        deadline,
        onTimeout: () => throw const NetworkException(timeout: true),
      );
    } finally {
      cancel.cancel();
    }
  }

  Future<Object?> _get(
    String path,
    Map<String, String> query,
    CancelToken cancel,
  ) async {
    try {
      final response = await _dio.get<ResponseBody>(
        path,
        queryParameters: query,
        cancelToken: cancel,
      );
      final body = response.data;
      final bytes = body == null ? Uint8List(0) : await _read(body);
      return _answer(response.statusCode ?? 0, response.headers, bytes);
    } on DioException catch (error) {
      throw NetworkException(timeout: _timedOut(error.type));
    } on AppException {
      rethrow;
    } on Exception {
      // A broken connection while reading, or an answer that is not JSON.
      throw const NetworkException();
    }
  }

  static bool _timedOut(DioExceptionType type) => switch (type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => true,
    _ => false,
  };

  /// The bytes of [body], or a [NetworkException] as soon as they pass
  /// [maxBytes], without reading the rest.
  static Future<Uint8List> _read(ResponseBody body) async {
    final declared = int.tryParse(
      body.headers['content-length']?.firstOrNull ?? '',
    );
    if (declared != null && declared > maxBytes) {
      throw const NetworkException();
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      if (bytes.length + chunk.length > maxBytes) {
        throw const NetworkException();
      }
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  }

  static Object? _answer(int status, Headers headers, Uint8List bytes) =>
      switch (status) {
        >= 200 && < 300 => jsonDecode(utf8.decode(bytes)),
        // A 400 without the `errors` of a Problem Details, as a proxy may
        // send it, is an answer the app cannot use (D-204).
        400 => switch (_problem(bytes)) {
          final problem when problem['errors'] is List<Object?> =>
            throw ValidationException(_fields(problem)),
          _ => throw const NetworkException(),
        },
        401 => throw const SessionExpiredException(),
        409 => switch (_problem(bytes)['code']) {
          final String code when _code.hasMatch(code) =>
            throw ConflictException(code),
          _ => throw const NetworkException(),
        },
        429 => throw NetworkException(retryAfter: _retryAfter(headers)),
        _ => throw const NetworkException(),
      };

  /// The Problem Details in [bytes], or an empty map if it cannot be read.
  static Map<Object?, Object?> _problem(Uint8List bytes) {
    try {
      return switch (jsonDecode(utf8.decode(bytes))) {
        final Map<Object?, Object?> problem => problem,
        _ => const {},
      };
    } on FormatException {
      return const {};
    }
  }

  /// The `code` of each field of `errors` by its JSON pointer; an entry
  /// that does not follow the contract is left out.
  static Map<String, String> _fields(Map<Object?, Object?> problem) => {
    if (problem['errors'] case final List<Object?> errors)
      for (final error in errors.take(_maxErrors))
        if (error
            case {'pointer': final String pointer, 'code': final String code}
            when pointer.length <= _maxPointer &&
                _pointer.hasMatch(pointer) &&
                _code.hasMatch(code))
          pointer: code,
  };

  /// What `Retry-After` asked to wait, in whole seconds (RFC 9110) and at
  /// most [maxRetryAfter], or [Duration.zero] if it is missing, repeated or
  /// cannot be read (D-183).
  static Duration _retryAfter(Headers headers) => switch (int.tryParse(
    headers['retry-after']?.singleOrNull?.trim() ?? '',
  )) {
    final seconds? when seconds > 0 => Duration(
      seconds: seconds < maxRetryAfter.inSeconds
          ? seconds
          : maxRetryAfter.inSeconds,
    ),
    _ => Duration.zero,
  };

  static String _checkedBaseUrl(String baseUrl) {
    final url = Uri.tryParse(baseUrl);
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        // dio drops a path of the base URL for the paths of the contract,
        // which start with `/`: it is refused instead of lost silently.
        (url.path.isNotEmpty && url.path != '/') ||
        url.hasQuery ||
        url.hasFragment) {
      // The URL is not a secret (SEC-MOB-02), but it is not repeated.
      throw ArgumentError('must be an absolute https URL', 'baseUrl');
    }
    return baseUrl;
  }

  static void _checkPath(String path) {
    final url = Uri.tryParse(path);
    if (url == null ||
        !path.startsWith('/') ||
        path.startsWith('//') ||
        url.hasScheme ||
        url.hasAuthority ||
        url.hasQuery ||
        url.hasFragment) {
      throw ArgumentError.value(path, 'path', 'must be a path of the API');
    }
  }
}
