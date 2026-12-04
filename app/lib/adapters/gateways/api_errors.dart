import 'dart:convert';
import 'dart:io' show HttpException, IOException;

import 'package:dio/dio.dart';
import 'package:hexa_application/hexa_application.dart';

/// Sends [request] to the API and throws, instead of what dio throws, the
/// exception of the application that ARQ-03 §2 gives for it (D-39, D-51).
///
/// Every gateway sends its requests through here, so the use cases only see
/// an [AppException] and `ExceptionAspect` turns it into its failure. An
/// error that the table does not name (a 403, 404 or 413, or a 400 without
/// `errors`) goes on as it is, and ends as an `UnexpectedFailure`: the app
/// should never cause one, so it is a programming error (D-211).
Future<T> callApi<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (error, stackTrace) {
    if (appExceptionOf(error) case final exception?) throw exception;
    Error.throwWithStackTrace(error, stackTrace);
  }
}

/// The [AppException] for [error] (ARQ-03 §2), or `null` if the table does
/// not name it.
///
/// Of a Problem Details answer it reads only `code`, the `errors` of a 400
/// and the `Retry-After` of a 429, besides the status: never `title` nor
/// `detail`, which the player does not see (D-51), and nothing of the body
/// is copied to a message (SEC-WEB-06).
///
/// A network error is a `timeout` whenever the request may have reached the
/// server, so `Register` and `Login` do not send it again (D-184): only an
/// error before the request went out is retried by them.
AppException? appExceptionOf(DioException error) => switch (error.type) {
  // The connection never opened: the request did not reach the server.
  DioExceptionType.connectionTimeout => const NetworkException(),
  // dio says the same when the server closed the connection after the
  // request went out, before its answer: then it is an HttpException.
  DioExceptionType.connectionError => NetworkException(
    timeout: error.error is HttpException,
  ),
  // It may have reached the server, or did and its answer was still being
  // read.
  DioExceptionType.sendTimeout ||
  DioExceptionType.receiveTimeout ||
  DioExceptionType.transformTimeout => const NetworkException(timeout: true),
  // The connection broke while the request was being sent or its answer
  // read.
  DioExceptionType.unknown when error.error is IOException =>
    const NetworkException(timeout: true),
  DioExceptionType.badResponse => _fromResponse(error.response),
  DioExceptionType.cancel ||
  DioExceptionType.badCertificate ||
  DioExceptionType.unknown => null,
};

AppException? _fromResponse(Response<Object?>? response) {
  final problem = _problemOf(response?.data);
  return switch ((response?.statusCode, problem)) {
    (400, {'errors': final List<Object?> errors}) => ValidationException({
      for (final error in errors)
        if (error case {
          'pointer': final String pointer,
          'code': final String code,
        })
          pointer: code,
    }),
    // A wrong email or password at login is not an expired session: it is
    // an error of the whole form, without saying which field (D-210).
    (401, {'code': 'invalid-credentials'}) => const ValidationException({
      '': 'invalid-credentials',
    }),
    (401, _) => const SessionExpiredException(),
    (409, {'code': final String code}) => ConflictException(code),
    (429, _) => NetworkException(retryAfter: _retryAfterOf(response)),
    // The server could not answer: like no network, the player reads "No
    // connection" and what was not synced stays pending (D-211). The
    // request reached the server, so it is a timeout (D-184).
    (final int status, _) when status >= 500 => const NetworkException(
      timeout: true,
    ),
    _ => null,
  };
}

/// The Problem Details of [body]: dio decodes `application/problem+json`
/// like any JSON, but a body it left as text is decoded here.
Map<String, Object?>? _problemOf(Object? body) {
  Object? decoded = body;
  if (body is String) {
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
  return decoded is Map<String, Object?> ? decoded : null;
}

/// What a 429 asks to wait in `Retry-After`, in seconds (RFC 6585), or
/// [Duration.zero] if the header is missing or cannot be read (D-183).
Duration _retryAfterOf(Response<Object?>? response) {
  final value = response?.headers['retry-after']?.firstOrNull;
  final seconds = value == null ? null : int.tryParse(value.trim());
  return seconds == null || seconds < 0
      ? Duration.zero
      : Duration(seconds: seconds);
}
