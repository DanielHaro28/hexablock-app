import 'package:hexa_application/hexa_application.dart';

/// A session store that keeps the session in memory (D-56).
final class InMemorySessionStore implements ISessionStore {
  /// A store that holds [session], or nothing.
  InMemorySessionStore([this.session]);

  /// The stored session, or `null`.
  Session? session;

  /// How many times the session was read.
  int reads = 0;

  @override
  Future<Session?> read() async {
    reads++;
    return session;
  }

  @override
  Future<void> write(Session session) async => this.session = session;

  @override
  Future<void> clear() async => session = null;
}
