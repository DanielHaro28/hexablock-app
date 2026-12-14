import 'ports/session_store.dart';
import 'session.dart';

/// The one [ISessionStore] of the app: it changes the session one operation
/// at a time, and forgets a session the API rejected only while it is
/// still the one kept (SEC-MOB-04, #371).
///
/// A request reads the session before it goes out, and its 401 may come
/// back after another account signed in. Clearing then would sign that
/// account out with a rejection that was not about its session. So the
/// client calls [forgetRejected], which compares and clears in the same
/// turn as the writes of signing in, signing out and the 401 of other
/// requests: no write can slip between the comparison and the clearing.
///
/// [read] keeps the contract of [ISessionStore]: it never throws (D-174).
/// A failure of [write], [clear] or [forgetRejected] goes to the caller,
/// and the next operation still runs.
final class GuardedSessionStore implements ISessionStore {
  /// Guards the session that [_store] keeps.
  GuardedSessionStore(this._store);

  final ISessionStore _store;

  /// The last operation asked for: the next one waits for it.
  Future<void> _last = Future.value();

  @override
  Future<Session?> read() => _inTurn(_store.read);

  @override
  Future<void> write(Session session) => _inTurn(() => _store.write(session));

  @override
  Future<void> clear() => _inTurn(_store.clear);

  /// Forgets the session kept if it is still [rejected], the one a request
  /// sent and the API rejected; another one is kept as it is.
  Future<void> forgetRejected(Session rejected) => _inTurn(() async {
    if (await _store.read() == rejected) await _store.clear();
  });

  Future<T> _inTurn<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}
