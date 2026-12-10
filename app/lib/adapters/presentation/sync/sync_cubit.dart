import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

/// How the sync of the progress went, for the screen that tells the player
/// (API-08).
sealed class SyncState {
  const SyncState();
}

/// Nothing to tell: no sync ran yet, there was nothing to send, or there is
/// no account to sync (RN-COM-81, D-174).
final class SyncIdle extends SyncState {
  /// Nothing to tell.
  const SyncIdle();

  @override
  bool operator ==(Object other) => other is SyncIdle;

  @override
  int get hashCode => (SyncIdle).hashCode;

  @override
  String toString() => 'SyncIdle()';
}

/// The queue is being sent; the player keeps playing (RN-COM-86).
final class SyncRunning extends SyncState {
  /// The queue is being sent.
  const SyncRunning();

  @override
  bool operator ==(Object other) => other is SyncRunning;

  @override
  int get hashCode => (SyncRunning).hashCode;

  @override
  String toString() => 'SyncRunning()';
}

/// The sync ended as [report] says (RN-COM-86).
final class SyncFinished extends SyncState {
  /// A sync that ended with [report].
  const SyncFinished(this.report);

  /// What was sent and what the server confirmed.
  final SyncReport report;

  @override
  bool operator ==(Object other) =>
      other is SyncFinished && other.report == report;

  @override
  int get hashCode => report.hashCode;

  @override
  String toString() => 'SyncFinished($report)';
}

/// The session of the account expired: the player has to sign in again
/// before the queue is sent, and the queue stays (RN-COM-87).
final class SyncNeedsSignIn extends SyncState {
  /// The session expired.
  const SyncNeedsSignIn();

  @override
  bool operator ==(Object other) => other is SyncNeedsSignIn;

  @override
  int get hashCode => (SyncNeedsSignIn).hashCode;

  @override
  String toString() => 'SyncNeedsSignIn()';
}

/// The sync failed because of [failure]; the queue stays for the next one
/// (ARQ-04 §4, step 4).
final class SyncFailed extends SyncState {
  /// A sync that failed because of [failure].
  const SyncFailed(this.failure);

  /// Why; the screen turns it into a text (RNF-50, D-51).
  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other is SyncFailed && other.failure == failure;

  @override
  int get hashCode => failure.hashCode;

  @override
  String toString() => 'SyncFailed($failure)';
}

/// The presenter of the sync of the progress (ARQ-03 §4, API-08): it sends
/// the queue when the app opens with a network and each time the network
/// comes back (RN-COM-86), and when it is asked to with [sync], as at the
/// end of a game (RF-72, D-223).
///
/// It never blocks the game: it runs `SyncProgress` on its own and tells
/// how it went through its state. Without a network it sends nothing and
/// the queue waits (RN-COM-85). With a session that expired it does not
/// send either, and asks the player to sign in (RN-COM-87): the
/// `SessionAspect` stops the sync before it reads the queue, so the queue
/// stays as it is. Without an account, or with nothing to send, there is
/// nothing to tell (D-174).
///
/// Two syncs never run at once: a [sync] while another one runs makes one
/// more run once it ends, for what was saved meanwhile (ARQ-04 §4, step 3).
///
/// When the account signs in, [pullAfterSignIn] downloads its progress
/// with `PullProgress` and then sends the queue (RN-COM-90, D-224). If the
/// download could not run or failed, it runs again the next time the
/// network comes back while the app is open; a download stopped for lack
/// of a session waits for the next sign-in instead (D-174). Two downloads
/// never run at once either: a sign-in while one runs makes one more run
/// once it ends, for the account that signed in last.
final class SyncCubit extends Cubit<SyncState> {
  /// The presenter that runs `SyncProgress` and, after a sign-in,
  /// `PullProgress` ([_pull]), when the network of the device is there.
  SyncCubit({
    required this._sync,
    required this._pull,
    required this._connectivity,
  }) : super(const SyncIdle());

  final ICommandService<(), SyncReport> _sync;
  final ICommandService<(), int> _pull;
  final IConnectivity _connectivity;

  /// How many sign-ins asked for a download.
  int _pullsAsked = 0;

  /// The sign-ins whose download ended, or stopped for lack of a session:
  /// the first [_pullsDone] of [_pullsAsked].
  int _pullsDone = 0;

  /// The downloads in progress, while [_pullLooping].
  Future<void> _pulling = Future<void>.value();

  /// Whether the downloads of [_pullLoop] go on: a sign-in then joins them.
  bool _pullLooping = false;

  /// Whether the network came back while the current download ran: if it
  /// fails, it runs once more instead of waiting for the next time.
  bool _cameBackWhilePulling = false;

  bool _started = false;
  StreamSubscription<bool>? _changes;

  /// Whether the device had a network the last time it was heard.
  bool _online = false;

  /// The runs in progress, while [_looping].
  Future<void> _running = Future<void>.value();

  /// Whether the runs of [_loop] go on: a [sync] then joins them.
  bool _looping = false;

  /// Whether a [sync] asked for one more run.
  bool _again = false;

  /// Starts hearing the network: the queue is sent now if the device has
  /// a network, and from then on each time it comes back (D-223). A second
  /// call does nothing.
  Future<void> start() async {
    if (_started || isClosed) return;
    _started = true;
    _online = await _connectivity.isOnline();
    if (isClosed) return;
    // The first value may be the state just read (IConnectivity.changes):
    // it changes nothing, as only a change from offline sends.
    _changes = _connectivity.changes.listen(_networkChanged);
    if (_online) unawaited(sync());
  }

  /// Sends the queue now, if the device has a network, and completes when
  /// the sync that includes this request ends. Nobody has to wait for it.
  Future<void> sync() {
    _again = true;
    if (_looping) return _running;
    _looping = true;
    return _running = _loop();
  }

  /// Downloads the progress of the account that just signed in, if the
  /// device has a network, and then sends the queue (D-224). Nobody has to
  /// wait for it; what it downloads does not change the state.
  Future<void> pullAfterSignIn() async {
    _pullsAsked++;
    await _pullIfPending();
    await sync();
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  void _networkChanged(bool online) {
    final cameBack = online && !_online;
    _online = online;
    if (!cameBack) return;
    if (_pullLooping) _cameBackWhilePulling = true;
    unawaited(_pullIfPending().then((_) => sync()));
  }

  /// Runs the download of the last sign-in if it has still to run and the
  /// device has a network, or joins the one that runs. It stays pending if
  /// the download fails, unless it failed for lack of a session (D-174).
  Future<void> _pullIfPending() {
    if (_pullLooping) return _pulling;
    _pullLooping = true;
    return _pulling = _pullLoop();
  }

  /// Downloads while a sign-in has its download pending and the device has
  /// a network. A failed download ends the loop and stays pending, unless
  /// another sign-in came meanwhile, which runs now, or the network came
  /// back meanwhile, which retries it once. [_pullLooping] turns `false`
  /// in the same step that sees nothing to run, as in [_loop].
  Future<void> _pullLoop() async {
    try {
      while (_pullsDone < _pullsAsked &&
          !isClosed &&
          await _connectivity.isOnline() &&
          !isClosed) {
        final asked = _pullsAsked;
        _cameBackWhilePulling = false;
        final result = await _pull.execute(());
        if (result case Left(value: final failure)
            when failure is! SessionFailure && asked == _pullsAsked) {
          if (!_cameBackWhilePulling) return;
          continue;
        }
        _pullsDone = asked;
      }
    } finally {
      _pullLooping = false;
    }
  }

  /// Runs while a [sync] asked for it. [_looping] turns `false` in the same
  /// step that sees no more requests, so a later [sync] starts a new loop
  /// instead of joining one that already ended.
  Future<void> _loop() async {
    try {
      while (_again) {
        _again = false;
        await _runOnce();
      }
    } finally {
      _looping = false;
    }
  }

  Future<void> _runOnce() async {
    if (isClosed || !await _connectivity.isOnline() || isClosed) return;
    final needsSignIn = state is SyncNeedsSignIn;
    if (!needsSignIn) emit(const SyncRunning());
    final result = await _sync.execute(());
    if (isClosed) return;
    emit(_stateOf(result, wasNeedsSignIn: needsSignIn));
  }

  static SyncState _stateOf(
    Either<AppFailure, SyncReport> result, {
    required bool wasNeedsSignIn,
  }) => switch (result) {
    Right(value: SyncReport(sent: 0)) => const SyncIdle(),
    Right(:final value) => SyncFinished(value),
    Left(value: SessionFailure(expired: true)) => const SyncNeedsSignIn(),
    Left(value: SessionFailure(expired: false)) =>
      wasNeedsSignIn ? const SyncNeedsSignIn() : const SyncIdle(),
    Left(:final value) => SyncFailed(value),
  };
}
