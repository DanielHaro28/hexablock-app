import 'dart:async';

import 'package:hexa_application/hexa_application.dart';
import 'package:test/test.dart';

import '../mothers/session_mother.dart';

/// The session of the app as a test sees it through [GuardedSessionStore]
/// (D-176, ESTRATEGIA-PRUEBAS §5.1): what it keeps after the API rejects a
/// session, while other operations change it (SEC-MOB-04, #371).
///
/// A test only says what happens: `given…` sets what the device keeps and
/// returns this API so the calls chain; a single `when…` runs the
/// operations; `then…` checks the session kept. The store under the guard
/// reads slowly when a test asks for it, so an operation that did not wait
/// its turn would use a session that changed meanwhile.
final class GuardedSessionStoreTestApi {
  final _store = _SlowSessionStore();
  late final _guard = GuardedSessionStore(_store);

  Object? _error;

  /// The device keeps [session].
  GuardedSessionStoreTestApi givenTheSession(Session session) {
    _store.session = session;
    return this;
  }

  /// Reading the device takes a while: it gives what it found when it
  /// started.
  GuardedSessionStoreTestApi givenReadingTakesAWhile() {
    _store.slow = true;
    return this;
  }

  /// The next write fails, as the secure storage does when the platform
  /// fails (D-174).
  GuardedSessionStoreTestApi givenTheNextWriteFails() {
    _store.writeFailure = const PersistenceException();
    return this;
  }

  /// The API rejected [rejected].
  Future<void> whenTheApiRejects(Session rejected) =>
      _guard.forgetRejected(rejected);

  /// The API rejected [rejected], and then, before that is done, another
  /// account signs in and its session [other] is kept.
  Future<void> whenAnotherAccountSignsInRightAfterTheApiRejects(
    Session rejected,
    Session other,
  ) async {
    final forgetting = _guard.forgetRejected(rejected);
    final keeping = _guard.write(other);
    await _store.letTheReadsGo();
    await Future.wait([forgetting, keeping]);
  }

  /// A session [failed] cannot be kept, and then the API rejects
  /// [rejected].
  Future<void> whenAWriteFailsAndThenTheApiRejects(
    Session failed,
    Session rejected,
  ) async {
    try {
      await _guard.write(failed);
    } on PersistenceException catch (error) {
      _error = error;
    }
    await _guard.forgetRejected(rejected);
  }

  /// The device keeps [session].
  Future<void> thenTheSessionKeptIs(Session session) async {
    expect(await _guard.read(), session);
  }

  /// The device keeps no session.
  Future<void> thenNoSessionIsKept() async {
    expect(await _guard.read(), isNull);
  }

  /// The failed write came out to its caller.
  void thenTheWriteFailed() {
    expect(_error, isA<PersistenceException>());
  }

  /// The token of the session the API rejects in the tests.
  static final rejected = SessionMother.of(accessToken: 'test-rejected-token');

  /// The token of the session of another account.
  static final other = SessionMother.of(accessToken: 'test-other-token');
}

/// A session store in memory whose reads, when [slow], give the session
/// kept when they started and only end once the test lets them go.
final class _SlowSessionStore implements ISessionStore {
  Session? session;
  bool slow = false;
  AppException? writeFailure;
  final _reads = <Completer<void>>[];

  @override
  Future<Session?> read() async {
    final found = session;
    if (slow) {
      final read = Completer<void>();
      _reads.add(read);
      await read.future;
    }
    return found;
  }

  @override
  Future<void> write(Session session) async {
    if (writeFailure case final failure?) {
      writeFailure = null;
      throw failure;
    }
    this.session = session;
  }

  @override
  Future<void> clear() async => session = null;

  /// Ends the reads under way, and any that starts later.
  Future<void> letTheReadsGo() async {
    slow = false;
    // A read only starts when the operation before it ended.
    await pumpEventQueue();
    for (final read in _reads) {
      read.complete();
    }
  }
}
