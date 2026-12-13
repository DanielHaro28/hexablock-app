import 'package:hexa_engine/hexa_engine.dart';

import 'errors.dart';
import 'game_completion.dart';
import 'progress.dart';

/// Immutable projection of the powers available in the active session (T-32, POD-03).
final class GamePowersSnapshot {
  GamePowersSnapshot({
    required List<PowerSpec> available,
    required List<PowerSpec> rescue,
    required this.used,
    required this.max,
  }) : available = List.unmodifiable(available),
       rescue = List.unmodifiable(rescue);

  final List<PowerSpec> available;
  final List<PowerSpec> rescue;
  final int used;
  final int max;

  @override
  bool operator ==(Object other) =>
      other is GamePowersSnapshot &&
      other.used == used &&
      other.max == max &&
      _sameSpecs(other.available, available) &&
      _sameSpecs(other.rescue, rescue);

  static bool _sameSpecs(List<PowerSpec> a, List<PowerSpec> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(used, max, Object.hashAll(available), Object.hashAll(rescue));
}

/// Immutable projection of the active game session for presentation (T-32).
///
/// Exposes only domain values and derived action flags without leaking
/// [GameSession] or [GameEngine].
final class GameSnapshot<C extends Coord, TState> {
  const GameSnapshot({
    required this.state,
    required this.phase,
    required this.canPause,
    required this.canResume,
    required this.canContinue,
    required this.canEndRescue,
    required this.isEnded,
    required this.canUndo,
    required this.canRedo,
    required this.undoSteps,
    required this.powersUsed,
    required this.supportsPowers,
    required this.levelId,
    required this.awaitingPayment,
    required this.activeTime,
    required this.token,
    this.powers,
  });

  final TState state;
  final GamePhase phase;
  final bool canPause;
  final bool canResume;
  final bool canContinue;
  final bool canEndRescue;
  final bool isEnded;
  final bool? canUndo;
  final bool? canRedo;
  final int undoSteps;
  final int powersUsed;
  final bool supportsPowers;
  final String? levelId;
  final bool awaitingPayment;
  final Duration? activeTime;
  final int token;
  final GamePowersSnapshot? powers;

  /// Returns a paused projection of this snapshot when a pause fails to flush
  /// after transitioning the engine (D-172).
  GameSnapshot<C, TState> asPaused() => GameSnapshot(
    state: state,
    phase: PausedPhase(inRescue: canEndRescue),
    canPause: false,
    canResume: true,
    canContinue: false,
    canEndRescue: false,
    isEnded: false,
    canUndo: canUndo == null ? null : false,
    canRedo: canRedo == null ? null : false,
    undoSteps: 0,
    powersUsed: powersUsed,
    supportsPowers: supportsPowers,
    levelId: levelId,
    awaitingPayment: awaitingPayment,
    activeTime: activeTime,
    token: token,
    powers: powers,
  );

  @override
  bool operator ==(Object other) =>
      other is GameSnapshot<C, TState> &&
      other.state == state &&
      other.phase == phase &&
      other.canPause == canPause &&
      other.canResume == canResume &&
      other.canContinue == canContinue &&
      other.canEndRescue == canEndRescue &&
      other.isEnded == isEnded &&
      other.canUndo == canUndo &&
      other.canRedo == canRedo &&
      other.undoSteps == undoSteps &&
      other.powersUsed == powersUsed &&
      other.supportsPowers == supportsPowers &&
      other.levelId == levelId &&
      other.awaitingPayment == awaitingPayment &&
      other.activeTime == activeTime &&
      other.token == token &&
      other.powers == powers;

  @override
  int get hashCode => Object.hash(
    state,
    phase,
    canPause,
    canResume,
    canContinue,
    canEndRescue,
    isEnded,
    canUndo,
    canRedo,
    undoSteps,
    powersUsed,
    supportsPowers,
    levelId,
    awaitingPayment,
    activeTime,
    token,
    powers,
  );

  @override
  String toString() =>
      'GameSnapshot(phase: $phase, canPause: $canPause, '
      'canUndo: $canUndo, canRedo: $canRedo, token: $token)';
}

/// Output of playing a turn (`ApplyMoveUseCase` or `UsePowerUseCase`).
final class GameTurnOutcome<C extends Coord, TState> {
  const GameTurnOutcome({
    required this.move,
    required this.snapshot,
    this.progress,
    this.completedLevelId,
    this.completionFailure,
  });

  final MoveResult<C, TState> move;
  final GameSnapshot<C, TState> snapshot;
  final VariantProgress? progress;
  final String? completedLevelId;
  final AppFailure? completionFailure;
}

/// Output of ending a rescue (`EndRescueUseCase`).
final class EndRescueOutcome<C extends Coord, TState> {
  const EndRescueOutcome({
    required this.snapshot,
    this.progress,
    this.completedLevelId,
  });

  final GameSnapshot<C, TState> snapshot;
  final VariantProgress? progress;
  final String? completedLevelId;
}

/// Owns the active [GameSession] and its lifecycle in Layer 2 (T-32).
///
/// Guarantees that any replaced, discarded or disposed [GameEngine] is closed
/// at most once even if operations overlap or finish late.
final class ActiveGameSession<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> {
  ActiveGameSession({this.completionFor});

  /// Returned when an operation requires an active session and none exists.
  static const noActiveSession = 'no-active-session';

  final GameCompletion<TState> Function(
    GameSession<C, TCell, TMove, TState> session,
  )?
  completionFor;

  final Expando<Future<void>> _closeMemo = Expando<Future<void>>();
  _ManagedSession<C, TCell, TMove, TState>? _current;
  Future<void>? _pendingTurn;
  bool _disposed = false;
  int _nextToken = 0;

  /// Whether a session is currently active and not disposed.
  bool get hasSession => !_disposed && _current != null;

  /// Whether this holder was disposed by closing the game screen.
  bool get isDisposed => _disposed;

  /// Current [GameSession], for Layer 2 use cases only.
  GameSession<C, TCell, TMove, TState>? get currentSession =>
      _disposed ? null : _current?.session;

  /// Current [GameCompletion], if any.
  GameCompletion<TState>? get currentCompletion =>
      _disposed ? null : _current?.completion;

  /// Pending in-flight turn future, if any.
  Future<void>? get pendingTurn => _pendingTurn;

  /// Current immutable snapshot, or `null` when no session is active.
  GameSnapshot<C, TState>? get snapshot {
    final current = _current;
    if (_disposed || current == null) return null;
    return _snapshotOf(current.session, current.completion, current.token);
  }

  /// Active time of the current session, or `null` when none is active.
  Duration? get activeTime => snapshot?.activeTime;

  /// Tracks an async turn operation so pause and close wait for completion.
  Future<T> runTurn<T>(Future<T> Function() work) {
    final future = work();
    _pendingTurn = future.then<void>((_) {}, onError: (_) {});
    return future.whenComplete(() {
      _pendingTurn = null;
    });
  }

  /// Installs [session], closing any previous session once.
  ///
  /// When [onAccepted] is given, it runs only if this holder is still active
  /// and accepts the replacement. If this holder was already disposed, closes
  /// [session] once and returns `null`.
  Future<GameSnapshot<C, TState>?> install(
    GameSession<C, TCell, TMove, TState> session, {
    void Function()? onAccepted,
  }) async {
    if (_disposed) {
      await closeDetached(session);
      return null;
    }
    onAccepted?.call();
    final previous = _current;
    final token = ++_nextToken;
    final completion = completionFor?.call(session);
    _current = _ManagedSession(session, completion, token);
    if (previous != null) {
      await _closeOnce(previous.session);
    }
    return _snapshotOf(session, completion, token);
  }

  /// Detaches the current session, waits for any pending turn, and closes it
  /// once.
  Future<void> closeCurrent() async {
    final current = _current;
    _current = null;
    final pending = _pendingTurn;
    if (pending != null) await pending;
    if (current != null) {
      await _closeOnce(current.session);
    }
  }

  /// Marks this holder disposed and closes the active session once.
  Future<void> dispose() async {
    _disposed = true;
    await closeCurrent();
  }

  /// Closes a detached [session] that was never installed, at most once.
  Future<void> closeDetached(GameSession<C, TCell, TMove, TState> session) =>
      _closeOnce(session);

  Future<void> _closeOnce(GameSession<C, TCell, TMove, TState> session) =>
      _closeMemo[session] ??= session.engine.close();

  GameSnapshot<C, TState> _snapshotOf(
    GameSession<C, TCell, TMove, TState> session,
    GameCompletion<TState>? completion,
    int token,
  ) {
    final engine = session.engine;
    final state = engine.state;
    final phase = engine.phase;
    final ended = switch (phase) {
      GameOverPhase() || VictoryPhase(canContinue: false) => true,
      _ => false,
    };
    final canUndo = session.undo?.canUndo;
    final powers = session.powers;
    final maxPowers = powers?.maxPowers(state) ?? 0;
    final powersUsed = powers?.powersUsed(state) ?? 0;
    final powersSnapshot = powers != null && maxPowers > 0
        ? GamePowersSnapshot(
            available: powers.availablePowers(state),
            rescue: powers.rescuePowers(state),
            used: powersUsed,
            max: maxPowers,
          )
        : null;
    return GameSnapshot(
      state: state,
      phase: phase,
      canPause: phase is! PausedPhase && phase.onPause() is PausedPhase,
      canResume: phase is PausedPhase,
      canContinue: phase is VictoryPhase && phase.canContinue,
      canEndRescue: phase is RescuePhase,
      isEnded: ended,
      canUndo: canUndo,
      canRedo: session.undo?.canRedo,
      undoSteps: canUndo == true ? (session.undo?.undoSteps ?? 0) : 0,
      powersUsed: powersUsed,
      supportsPowers: powers != null,
      levelId: switch (state) {
        ILevelBased(:final levelId) => levelId,
        _ => null,
      },
      awaitingPayment: completion?.awaitingPayment ?? false,
      activeTime: ended
          ? (completion?.activeTime ?? session.timer?.activeTime)
          : session.timer?.activeTime,
      token: token,
      powers: powersSnapshot,
    );
  }
}

final class _ManagedSession<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> {
  const _ManagedSession(this.session, this.completion, this.token);

  final GameSession<C, TCell, TMove, TState> session;
  final GameCompletion<TState>? completion;
  final int token;
}
