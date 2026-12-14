import 'dart:async';

import '../board/coord.dart';
import '../session/capabilities.dart';
import '../time/timed_engine.dart';
import '../undo/move_command.dart';
import '../undo/restorable.dart';
import 'game_event.dart';
import 'game_outcome.dart';
import 'game_phase.dart';
import 'game_rules.dart';
import 'game_state.dart';
import 'move_result.dart';
import 'rejection_reason.dart';
import 'turn_result.dart';

/// The engine's reason: the current phase does not accept moves (RN-COM-24).
///
/// Its constructor is private, so only the engine can give this reason; the
/// rules use `InvalidMove` or a reason of their own (D-95).
final class NotAcceptingMoves extends RejectionReason {
  const NotAcceptingMoves._();

  @override
  String toString() => 'NotAcceptingMoves()';
}

/// Plays a game with any rules on any board: one engine for every variant
/// and cell shape (RNF-01, RNF-02).
///
/// It keeps the current state and [phase], plays each submitted move with
/// the rules (Strategy) and delegates the life cycle to the phase (State).
/// Each call reports what happened, in order (D-32, D-94):
///
/// - [submit] returns a `MoveResult` with the events, so the screen gets
///   them in the same call.
/// - [syncEvents] delivers the same events before the call returns, for the
///   listeners inside the domain that must be up to date when the screen
///   redraws (undo history, active timer). A synchronous listener must not
///   call [submit], [pause], [resume] or [continuePlaying]: the engine throws
///   a [StateError] if it does.
/// - [events] delivers them a moment later, for the listeners that are not
///   urgent (audio, analytics).
/// - [committedTurns] delivers one `MoveCommand` per turn played, for the
///   undo history (D-31), and [restore] goes back to one of its states.
///
/// Type constraints: the same as `IGameRules`.
final class GameEngine<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements UndoableEngine<TMove, TState>, TimedEngine {
  /// An engine that starts playing [initialState] with [rules]. The variant's
  /// factory builds the state, or the saved-game codec reads it (D-93).
  GameEngine(this._rules, TState initialState, {this.powers})
    : _state = initialState,
      _phase = const PlayingPhase();

  /// An engine that continues [savedState] in the paused phase (RN-COM-34,
  /// D-111): a saved game always comes back paused, and only `resume` takes
  /// it back to playing or rescue (RN-POD-22). Nothing is published, because nothing happened yet;
  /// an `ActiveTimer` built on it stays stopped until `resume`.
  ///
  /// The saved game is always one that was going on (D-110): a finished game
  /// is never saved, so the engine does not evaluate [savedState].
  GameEngine.paused(
    this._rules,
    TState savedState, {
    this.powers,
    bool inRescue = false,
  }) : _state = savedState,
       _phase = PausedPhase(inRescue: inRescue);

  /// Optional power rules supplied by the variant factory.
  final IPowerCapable<TState, TMove>? powers;

  final IGameRules<C, TCell, TMove, TState> _rules;
  final _sync = StreamController<GameEvent<C>>.broadcast(sync: true);
  final _async = StreamController<GameEvent<C>>.broadcast();
  final _committed = StreamController<MoveCommand<TMove, TState>>.broadcast(
    sync: true,
  );
  TState _state;
  GamePhase _phase;
  bool _publishing = false;
  Completer<void>? _pendingTurn;

  /// The current state of the game.
  @override
  TState get state => _state;

  /// The current phase of the game.
  @override
  GamePhase get phase => _phase;

  /// Every event, delivered before the call that caused it returns.
  @override
  Stream<GameEvent<C>> get syncEvents => _sync.stream;

  /// Every event, delivered a moment after the call that caused it returns.
  Stream<GameEvent<C>> get events => _async.stream;

  /// One command per turn played, with the move and the states before and
  /// after it, delivered before `submit` returns and after the turn's events
  /// on [syncEvents]. A turn that ends the game is also sent: after a victory
  /// that lets the player keep playing, it can still be undone (RN-COM-63).
  /// A rejected move sends nothing (RN-COM-21). Its listeners must not call
  /// the engine either (D-32).
  @override
  Stream<MoveCommand<TMove, TState>> get committedTurns => _committed.stream;

  /// Whether [close] was called. A closed engine cannot be used.
  bool get isClosed => _sync.isClosed;

  /// Plays [move] if the phase accepts it.
  ///
  /// - A played turn goes through the resolving phase and publishes
  ///   `PhaseChanged` to resolving, the events of the rules in order,
  ///   `ScoreChanged` if the score changed and `PhaseChanged` to the phase
  ///   the turn led to (D-94).
  /// - A rejected move (by the phase, RN-COM-24, or by the rules, RN-COM-21)
  ///   changes nothing and publishes only `MoveRejected`.
  ///
  /// If the rules throw, the engine goes back to the state and phase it had
  /// and rethrows.
  MoveResult<C, TState> submit(TMove move) {
    _checkUsable('submit');
    final power = powers?.powerOf(move);
    switch (_play(move, power)) {
      case RejectedTurn(:final reason):
        return _reject(reason);
      case final PlayedTurn<C, TState> played:
        final result = _accepted(played, _rescueOptions(played).isNotEmpty);
        _commit(move, result, power);
        return result;
    }
  }

  /// Prepares a move inside [work] and commits it only after [work] succeeds.
  ///
  /// [work] can decline the turn by returning without calling its callback, by
  /// throwing, or by returning a value for which [shouldCommit] returns `false`.
  /// [canRescue] is consulted only on a defeat with eligible rescue powers.
  /// Until the work succeeds, no turn events or undo history are published.
  Future<R> submitWith<R>(
    TMove move,
    Future<R> Function(Future<MoveResult<C, TState>> Function() play) work, {
    FutureOr<bool> Function(List<PowerSpec> powers)? canRescue,
    bool Function(R result)? shouldCommit,
  }) async {
    _checkUsable('submitWith');
    final pending = _pendingTurn = Completer<void>();
    var played = false;
    MoveResult<C, TState>? prepared;
    PowerSpec? power;
    try {
      final result = await work(() async {
        if (played) throw StateError('A pending turn can only be played once');
        played = true;
        power = powers?.powerOf(move);
        switch (_play(move, power)) {
          case RejectedTurn(:final reason):
            return prepared = _rejected(reason);
          case final PlayedTurn<C, TState> accepted:
            final rescue = _rescueOptions(accepted);
            final offerRescue =
                rescue.isNotEmpty && (await canRescue?.call(rescue) ?? true);
            return prepared = _accepted(accepted, offerRescue);
        }
      });
      if (shouldCommit?.call(result) ?? true) {
        switch (prepared) {
          case final AcceptedMove<C, TState> accepted:
            _commit(move, accepted, power);
          case final RejectedMove<C, TState> rejected:
            _publish(rejected.events);
          case null:
            break;
        }
      }
      return result;
    } finally {
      _pendingTurn = null;
      pending.complete();
    }
  }

  TurnResult<C, TState> _play(TMove move, PowerSpec? power) {
    final before = _phase;
    if (!before.acceptsMoves ||
        (before.acceptsOnlyRescuePowers && power?.isRescue != true)) {
      return RejectedTurn(_state, const NotAcceptingMoves._());
    }

    _phase = before.onTurnStarted();
    try {
      return _rules.playTurn(_state, move);
    } finally {
      _phase = before;
    }
  }

  List<PowerSpec> _rescueOptions(PlayedTurn<C, TState> turn) =>
      turn.outcome is Defeat
      ? powers?.rescuePowers(turn.state) ?? const []
      : const [];

  AcceptedMove<C, TState> _accepted(
    PlayedTurn<C, TState> turn,
    bool canRescue,
  ) {
    final outcome = turn.outcome is Defeat
        ? Defeat(canRescue: canRescue)
        : turn.outcome;
    final resolving = _phase.onTurnStarted();
    final next = resolving.onTurnFinished(outcome);
    final score = turn.state.score;
    return AcceptedMove(
      turn.state,
      List<GameEvent<C>>.unmodifiable([
        PhaseChanged<C>(_phase, resolving),
        ...turn.events,
        if (score != _state.score) ScoreChanged<C>(_state.score, score),
        PhaseChanged<C>(resolving, next),
      ]),
      outcome,
    );
  }

  void _commit(TMove move, AcceptedMove<C, TState> turn, PowerSpec? power) {
    final before = _state;
    final fromRescue = _phase.acceptsOnlyRescuePowers;
    _state = turn.state;
    _phase = _phase.onTurnStarted().onTurnFinished(turn.outcome);
    _publish(
      turn.events,
      committed: MoveCommand(
        move,
        before,
        _state,
        changesBoard: power?.changesBoard ?? true,
        fromRescue: fromRescue,
      ),
    );
  }

  /// Why [move] would be rejected now, or `null` if it would be played: the
  /// same answer [submit] would give, without playing it (D-138).
  ///
  /// It gives [NotAcceptingMoves] if the phase does not accept moves
  /// (RN-COM-24) and otherwise asks the rules. Nothing changes and nothing
  /// is published, so the screen can call it on every step of a drag. A
  /// synchronous listener may call it too, since it only reads.
  ///
  /// Throws a [StateError] if the engine is closed.
  RejectionReason? check(TMove move) {
    if (isClosed) throw StateError('check: the engine is closed');
    if ((_pendingTurn != null && !_publishing) || !_phase.acceptsMoves) {
      return const NotAcceptingMoves._();
    }
    if (_phase.acceptsOnlyRescuePowers &&
        powers?.powerOf(move)?.isRescue != true) {
      return const NotAcceptingMoves._();
    }
    return _rules.rejectionOf(_state, move);
  }

  /// Ends a rescue with the current state and score (RN-POD-22).
  void endRescue() {
    _checkUsable('endRescue');
    _moveTo(switch (_phase) {
      PausedPhase(inRescue: true) => const GameOverPhase(),
      _ => _phase.onEndRescue(),
    });
  }

  /// Pauses a game in play or in rescue (RN-COM-31, RN-COM-32). In any other
  /// phase it does nothing.
  void pause() {
    _checkUsable('pause');
    _moveTo(_phase.onPause());
  }

  /// Resumes a paused game (RN-COM-31). In any other phase it does nothing.
  void resume() {
    _checkUsable('resume');
    _moveTo(_phase.onResume());
  }

  /// Keeps playing after a victory whose outcome allows it (RN-COM-31). In
  /// any other phase it does nothing.
  void continuePlaying() {
    _checkUsable('continuePlaying');
    _moveTo(_phase.onContinue());
  }

  /// Goes back (undo) or forward (redo) to [snapshot], a state of a
  /// `MoveCommand` (D-31). The phase does not change (D-102).
  ///
  /// It publishes `StateRestored` and, if the score changed, `ScoreChanged`
  /// after it (D-103). The active time is not restored: it is not part of
  /// the state (D-106).
  ///
  /// Throws a [StateError] if the current phase does not allow undo, for
  /// example after a defeat (RN-COM-63); `UndoHistory.canUndo` checks it
  /// first, so this only stops a caller that skips the history.
  @override
  void restore(TState snapshot) {
    _checkUsable('restore');
    if (!_phase.allowsUndo) {
      throw StateError('restore: $_phase does not allow undo (RN-COM-63)');
    }
    final scoreBefore = _state.score;
    _state = snapshot;
    _publish([
      StateRestored<C>(),
      if (snapshot.score != scoreBefore)
        ScoreChanged<C>(scoreBefore, snapshot.score),
    ]);
  }

  /// Closes the three streams. The engine cannot be used afterwards; closing it
  /// again does nothing. Like the other operations, it throws a [StateError]
  /// if a synchronous listener calls it, so a turn is never cut in half.
  Future<void> close() {
    if (_publishing) {
      throw StateError('close: called from a synchronous listener (D-32)');
    }
    if (isClosed) return Future.value();
    if (_pendingTurn case final pending?) {
      return pending.future.then((_) => close());
    }
    return Future.wait([_sync.close(), _async.close(), _committed.close()]);
  }

  RejectedMove<C, TState> _reject(RejectionReason reason) {
    final result = _rejected(reason);
    _publish(result.events);
    return result;
  }

  RejectedMove<C, TState> _rejected(RejectionReason reason) => RejectedMove(
    reason,
    List<GameEvent<C>>.unmodifiable([MoveRejected<C>(reason)]),
  );

  void _moveTo(GamePhase next) {
    if (next == _phase) return;
    final event = PhaseChanged<C>(_phase, next);
    _phase = next;
    _publish([event]);
  }

  void _publish(
    List<GameEvent<C>> events, {
    MoveCommand<TMove, TState>? committed,
  }) {
    _publishing = true;
    try {
      events.forEach(_sync.add);
      if (committed != null) _committed.add(committed);
    } finally {
      _publishing = false;
    }
    events.forEach(_async.add);
  }

  void _checkUsable(String operation) {
    if (_pendingTurn != null) throw StateError('$operation: a turn is pending');
    if (isClosed) {
      throw StateError('$operation: the engine is closed');
    }
    if (_publishing) {
      throw StateError('$operation: called from a synchronous listener (D-32)');
    }
  }
}
