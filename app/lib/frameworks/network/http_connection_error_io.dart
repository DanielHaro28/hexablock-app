import 'dart:io' show HttpException;

/// Whether [error] is a platform [HttpException], indicating the request went
/// out before the connection closed (D-184, D-211).
bool isHttpConnectionError(Object? error) => error is HttpException;
