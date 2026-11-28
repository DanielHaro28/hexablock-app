import 'package:hexa_application/hexa_application.dart';

/// A session store that keeps the session in memory (D-56).
final class InMemorySessionStore implements ISessionStore {
  /// A store that holds [session], or nothing.
  InMemorySessionStore([this.session]);

  /// The stored session, or `null`.
  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session session) async => this.session = session;

  @override
  Future<void> clear() async => session = null;
}
