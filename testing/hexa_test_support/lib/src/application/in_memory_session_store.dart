import 'package:hexa_application/hexa_application.dart';

/// A session store that keeps the session in memory (D-56).
final class InMemorySessionStore implements ISessionStore {
  /// A store that holds [session], or nothing.
  InMemorySessionStore([this.session]);

  /// The stored session, or `null`.
  Session? session;

  /// What `write` and `clear` throw instead of changing the session, as the
  /// secure storage does when the platform fails (D-174).
  AppException? failure;

  /// What `read` throws instead of giving the session, as the secure
  /// storage does when the platform fails.
  AppException? readFailure;

  @override
  Future<Session?> read() async {
    if (readFailure case final failure?) throw failure;
    return session;
  }

  @override
  Future<void> write(Session session) async {
    if (failure case final failure?) throw failure;
    this.session = session;
  }

  @override
  Future<void> clear() async {
    if (failure case final failure?) throw failure;
    session = null;
  }
}
