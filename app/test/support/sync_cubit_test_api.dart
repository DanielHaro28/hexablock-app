import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/sync/sync_cubit.dart';

/// The presenter of the sync as a test sees it (D-176, ESTRATEGIA-PRUEBAS
/// §5.1): when the queue goes out and what the player is told (API-08).
///
/// A test only says what happens: `given…` sets the network and how the
/// sync ends, and returns this API so the calls chain; a single `when…`
/// changes the network or asks for a sync, and lets the sync run; and
/// `then…` checks the last state and how many syncs ran. The sync is a
/// stub of `SyncProgress` that counts its runs (D-56) and the network a
/// [FakeConnectivity], which gives each new listener the state it has, as
/// Android does; the presenter starts hearing it in each `when…`, as when
/// the app opens.
final class SyncCubitTestApi {
  final _network = FakeConnectivity();
  final _sync = _StubSync();
  final _pull = _StubPull();
  late final _connectivity = _SlowToAnswer(_network);
  SyncCubit? _cubit;

  /// The device has no network.
  SyncCubitTestApi givenTheDeviceIsOffline() {
    _network.goOffline();
    return this;
  }

  /// The sync sends the queue and ends with [report].
  SyncCubitTestApi givenTheSyncReports(SyncReport report) {
    _sync.answer = Right(report);
    return this;
  }

  /// The session of the account expired: the sync does not run (D-174).
  SyncCubitTestApi givenTheSessionExpired() {
    _sync.answer = const Left(SessionFailure(expired: true));
    return this;
  }

  /// No account is signed in: the sync does not run (D-174).
  SyncCubitTestApi givenThereIsNoAccount() {
    _sync.answer = const Left(SessionFailure(expired: false));
    return this;
  }

  /// The sync ends with [failure], after its retries.
  SyncCubitTestApi givenTheSyncFails(AppFailure failure) {
    _sync.answer = Left(failure);
    return this;
  }

  /// The sync takes long: it ends only when the test ends.
  SyncCubitTestApi givenTheSyncIsSlow() {
    _sync.held = Completer<void>();
    return this;
  }

  /// The first download of the progress ends with [failure]; the next ones
  /// work.
  SyncCubitTestApi givenTheFirstDownloadFails(AppFailure failure) {
    _pull.firstAnswer = Left(failure);
    return this;
  }

  /// The app opens: the presenter starts hearing the network.
  Future<void> whenTheAppOpens() => _when(() {});

  /// The network comes back.
  Future<void> whenTheNetworkComesBack() => _when(_network.goOnline);

  /// The network goes away.
  Future<void> whenTheNetworkGoesAway() => _when(_network.goOffline);

  /// Something asks for a sync, as the end of a game.
  Future<void> whenASyncIsAsked() => _when(() => _theCubit.sync());

  /// A sync fails with an expired session, then a later sync runs without a
  /// session (`SessionFailure(expired: false)`).
  Future<void> whenASyncRunsAfterSessionExpired() => _when(() async {
    _sync.answer = const Left(SessionFailure(expired: true));
    await _theCubit.sync();
    _sync.answer = const Left(SessionFailure(expired: false));
    await _theCubit.sync();
  });

  /// The app opens and, once its first sync ended, something asks for
  /// another one.
  Future<void> whenASyncIsAskedAfterTheAppOpened() => _when(() async {
    await pumpEventQueue();
    await _theCubit.sync();
  });

  /// The network comes back, and a sync is asked twice while the first
  /// one runs.
  Future<void> whenASyncIsAskedTwiceWhileTheFirstRuns() => _when(() async {
    final held = _sync.held = Completer<void>();
    _network.goOnline();
    await pumpEventQueue();
    unawaited(_theCubit.sync());
    unawaited(_theCubit.sync());
    held.complete();
  });

  /// The account signs in, as the login asks the presenter (D-224).
  Future<void> whenTheAccountSignsIn() =>
      _when(() => _theCubit.pullAfterSignIn());

  /// The account signs in; then the network goes away and comes back.
  Future<void> whenTheNetworkComesBackAfterASignIn() => _when(() async {
    await _theCubit.pullAfterSignIn();
    _network.goOffline();
    await pumpEventQueue();
    _network.goOnline();
  });

  /// The account signs in while the device is still telling whether it
  /// has a network, and meanwhile the network goes away and comes back.
  Future<void> whenTheNetworkComesBackWhileTheAccountSignsIn() =>
      _when(() async {
        final held = _connectivity.held = Completer<void>();
        final signedIn = _theCubit.pullAfterSignIn();
        _network.goOffline();
        await pumpEventQueue();
        _network.goOnline();
        await pumpEventQueue();
        held.complete();
        await signedIn;
      });

  /// An account signs in and, while its download runs, another account
  /// signs in.
  Future<void> whenAnotherAccountSignsInWhileTheDownloadRuns() =>
      _when(_anotherAccountSignsInWhileTheDownloadRuns);

  /// An account signs in and, while its download runs, another account
  /// signs in; then the network goes away and comes back.
  Future<void> whenTheNetworkComesBackAfterAnotherAccountSignedIn() =>
      _when(() async {
        await _anotherAccountSignsInWhileTheDownloadRuns();
        _network.goOffline();
        await pumpEventQueue();
        _network.goOnline();
      });

  /// The account signs in and, while its download runs, the network goes
  /// away and comes back; then the download ends.
  Future<void> whenTheNetworkComesBackWhileTheDownloadRuns() => _when(() async {
    final held = _pull.firstHeld = Completer<void>();
    final signedIn = _theCubit.pullAfterSignIn();
    await pumpEventQueue();
    _network.goOffline();
    await pumpEventQueue();
    _network.goOnline();
    await pumpEventQueue();
    held.complete();
    await signedIn;
  });

  /// The presenter is closed, and then the network comes back.
  Future<void> whenTheNetworkComesBackAfterItCloses() => _when(() async {
    await _theCubit.close();
    _network.goOnline();
  });

  /// The last state is [state].
  void thenTheStateIs(SyncState state) => expect(_theCubit.state, state);

  /// The sync ran [times] times.
  void thenTheSyncRan(int times) => expect(_sync.runs, times);

  /// The download of the progress ran [times] times.
  void thenTheDownloadRan(int times) => expect(_pull.runs, times);

  /// No download of the progress started while another one ran.
  void thenTheDownloadsNeverOverlapped() => expect(_pull.mostAtOnce, 1);

  SyncCubit get _theCubit => _cubit ?? (throw StateError('no when… ran'));

  Future<void> _anotherAccountSignsInWhileTheDownloadRuns() async {
    final held = _pull.firstHeld = Completer<void>();
    final first = _theCubit.pullAfterSignIn();
    await pumpEventQueue();
    final second = _theCubit.pullAfterSignIn();
    await pumpEventQueue();
    held.complete();
    await Future.wait([first, second]);
  }

  Future<void> _when(FutureOr<void> Function() action) async {
    if (_cubit != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    final cubit = _cubit = SyncCubit(
      sync: _sync,
      pull: _pull,
      connectivity: _connectivity,
    );
    addTearDown(() async {
      if (_sync.held case final held? when !held.isCompleted) held.complete();
      if (_connectivity.held case final held? when !held.isCompleted) {
        held.complete();
      }
      if (_pull.firstHeld case final held? when !held.isCompleted) {
        held.complete();
      }
      await cubit.close();
      await _network.close();
    });
    await cubit.start();
    await action();
    await pumpEventQueue();
  }
}

/// The network of [_inner], whose [isOnline] answers only once [held]
/// completes, if it is set: a device that takes long to tell.
final class _SlowToAnswer implements IConnectivity {
  _SlowToAnswer(this._inner);

  final IConnectivity _inner;
  Completer<void>? held;

  @override
  Future<bool> isOnline() async {
    if (held case final held? when !held.isCompleted) await held.future;
    return _inner.isOnline();
  }

  @override
  Stream<bool> get changes => _inner.changes;
}

/// `SyncProgress` as the presenter sees it: it answers [answer] and counts
/// its runs; while [held] is not complete, it does not end.
final class _StubSync implements ICommandService<(), SyncReport> {
  Either<AppFailure, SyncReport> answer = const Right(SyncReport.nothingToSend);
  Completer<void>? held;
  int runs = 0;

  @override
  Future<Either<AppFailure, SyncReport>> execute(() command) async {
    runs++;
    if (held case final held? when !held.isCompleted) await held.future;
    return answer;
  }
}

/// `PullProgress` as the presenter sees it: it answers [firstAnswer] the
/// first time, if set, and then that it took nothing; it counts its runs
/// and the most that ran at once. While [firstHeld] is not complete, the
/// first run does not end.
final class _StubPull implements ICommandService<(), int> {
  Either<AppFailure, int>? firstAnswer;
  Completer<void>? firstHeld;
  int runs = 0;
  int mostAtOnce = 0;
  int _atOnce = 0;

  @override
  Future<Either<AppFailure, int>> execute(() command) async {
    final run = ++runs;
    _atOnce++;
    if (_atOnce > mostAtOnce) mostAtOnce = _atOnce;
    try {
      if (firstHeld case final held? when run == 1) await held.future;
      if (firstAnswer case final answer? when run == 1) return answer;
      return const Right(0);
    } finally {
      _atOnce--;
    }
  }
}
