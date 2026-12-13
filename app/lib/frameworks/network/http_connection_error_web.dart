/// On the web there is no `dart:io` [HttpException]; browser fetch errors do
/// not expose socket-level half-open state.
bool isHttpConnectionError(Object? error) => false;
