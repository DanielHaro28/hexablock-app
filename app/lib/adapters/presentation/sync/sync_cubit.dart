import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';

/// How the sync of the progress went, for the screen that tells the player
/// (API-08).
sealed class SyncState {
  const SyncState();
}

/// Nothing to tell: no sync ran yet, or there is no account to sync
/// (RN-COM-81, D-174).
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
/// the queue when the network comes back (RN-COM-86), and when it is asked
/// to with [sync].
///
/// It never blocks the game: it runs `SyncProgress` on its own and tells
/// how it went through its state. Without a network it sends nothing and
/// the queue waits (RN-COM-85). With a session that expired it does not
/// send either, and asks the player to sign in (RN-COM-87): the
/// `SessionAspect` stops the sync before it reads the queue, so the queue
/// stays as it is. Without an account there is nothing to send and nothing
/// to tell (D-174).
///
/// Two syncs never run at once: a [sync] while another one runs makes one
/// more run once it ends, for what was saved meanwhile (ARQ-04 §4, step 3).
final class SyncCubit extends Cubit<SyncState> {
  /// The presenter that runs `SyncProgress` when the network of the device
  /// comes back.
  SyncCubit({required this._sync, required this._connectivity})
    : super(const SyncIdle());

  final ICommandService<(), SyncReport> _sync;
  final IConnectivity _connectivity;

  StreamSubscription<bool>? _changes;
  bool _online = false;

  /// The sync in progress, if any.
  Future<void>? _running;

  /// Whether a [sync] came while another one ran.
  bool _again = false;

  /// Starts hearing the network: from now on, each time it comes back the
  /// queue is sent. A second call does nothing.
  Future<void> start() async {
    if (_changes != null || isClosed) return;
    _changes = _connectivity.changes.listen(_networkChanged);
    _online = await _connectivity.isOnline();
  }

  /// Sends the queue now, if the device has a network, and completes when
  /// the sync ends. Nobody has to wait for it.
  Future<void> sync() {
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _run().whenComplete(() => _running = null);
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return super.close();
  }

  void _networkChanged(bool online) {
    final cameBack = online && !_online;
    _online = online;
    if (cameBack) unawaited(sync());
  }

  Future<void> _run() async {
    do {
      _again = false;
      if (!await _connectivity.isOnline() || isClosed) return;
      emit(const SyncRunning());
      final result = await _sync.execute(());
      if (isClosed) return;
      emit(_stateOf(result));
    } while (_again);
  }

  static SyncState _stateOf(Either<AppFailure, SyncReport> result) =>
      switch (result) {
        Right(:final value) => SyncFinished(value),
        Left(value: SessionFailure(expired: true)) => const SyncNeedsSignIn(),
        Left(value: SessionFailure(expired: false)) => const SyncIdle(),
        Left(:final value) => SyncFailed(value),
      };
}
