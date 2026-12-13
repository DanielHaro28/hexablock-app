import 'package:hexa_engine/hexa_engine.dart';

import 'active_game_session.dart';
import 'command_service.dart';
import 'either.dart';
import 'errors.dart';
import 'game_progress_consolidator.dart';
import 'use_cases/start_game_use_case.dart';

/// Outcome of starting an initial game session and loading its record (D-221).
sealed class GameStartOutcome<C extends Coord, TState> {
  const GameStartOutcome();
}

/// The initial game started and became active.
final class GameStarted<C extends Coord, TState>
    extends GameStartOutcome<C, TState> {
  /// Creates a start outcome with [snapshot] and an optional [warningFailure].
  const GameStarted({required this.snapshot, this.warningFailure});

  /// Initial immutable snapshot of the started game.
  final GameSnapshot<C, TState> snapshot;

  /// Non-fatal failure while preserving a replaced record or reading the
  /// initial record.
  final AppFailure? warningFailure;
}

/// Starting the initial game failed with [failure].
final class GameStartFailed<C extends Coord, TState>
    extends GameStartOutcome<C, TState> {
  /// Creates a failed start outcome with [failure].
  const GameStartFailed(this.failure);

  /// Why the game could not start.
  final AppFailure failure;
}

/// Starting the initial game was cancelled before completion.
final class GameStartCancelled<C extends Coord, TState>
    extends GameStartOutcome<C, TState> {
  /// Creates a cancelled start outcome.
  const GameStartCancelled();
}

/// Outcome of replacing the active game with a new or restarted one (D-259).
sealed class GameReplaceOutcome<C extends Coord, TState> {
  const GameReplaceOutcome();
}

/// The replacement game started and became the active session.
final class GameReplaced<C extends Coord, TState>
    extends GameReplaceOutcome<C, TState> {
  /// Creates a replacement outcome with [snapshot] and optional
  /// [warningFailure].
  const GameReplaced({required this.snapshot, this.warningFailure});

  /// Snapshot of the newly started game.
  final GameSnapshot<C, TState> snapshot;

  /// Non-fatal failure while settling the previous record or reading the new
  /// record.
  final AppFailure? warningFailure;
}

/// Starting the replacement game failed; the previous game remains active.
final class GameReplaceFailed<C extends Coord, TState>
    extends GameReplaceOutcome<C, TState> {
  /// Creates a failed replacement outcome with [failure].
  const GameReplaceFailed(this.failure);

  /// Why the replacement game could not start.
  final AppFailure failure;
}

/// Replacing the active game was cancelled before completion.
final class GameReplaceCancelled<C extends Coord, TState>
    extends GameReplaceOutcome<C, TState> {
  /// Creates a cancelled replacement outcome.
  const GameReplaceCancelled();
}

/// Outcome of attempting to leave the active game (D-216).
sealed class GameLeaveOutcome {
  const GameLeaveOutcome();
}

/// The game was settled/removed and the screen may leave.
final class GameLeft extends GameLeaveOutcome {
  /// Creates a completed leave outcome.
  const GameLeft();
}

/// Leaving was blocked by [failure]; the screen stays open.
final class GameLeaveBlocked extends GameLeaveOutcome {
  /// Creates a blocked leave outcome with [failure].
  const GameLeaveBlocked(this.failure);

  /// Why leaving could not complete.
  final AppFailure failure;
}

/// Leaving was cancelled because the active session closed or changed.
final class GameLeaveCancelled extends GameLeaveOutcome {
  /// Creates a cancelled leave outcome.
  const GameLeaveCancelled();
}

/// Coordinates start, replacement, and leave lifecycle policies in Layer 2
/// (D-216, D-221, D-259, T-38).
final class GameLifecycleCoordinator<
  C extends Coord,
  TState extends GameState<C, Object>
> {
  /// Creates a lifecycle coordinator backed by [_startGame], [_progress], and
  /// [_handlesCompletion].
  GameLifecycleCoordinator({
    required this._startGame,
    required this._progress,
    required this._handlesCompletion,
  });

  final ICommandService<StartOptions, GameSnapshot<C, TState>> _startGame;
  final GameProgressConsolidator<C, TState> _progress;
  final bool _handlesCompletion;

  bool _leaveWarned = false;

  /// Clears the warn-once flag after the player resumes playing.
  void resetLeaveWarning() {
    _leaveWarned = false;
  }

  /// Starts the game for [options], preserving any replaced saved record first
  /// (D-221) and reading the initial record.
  Future<GameStartOutcome<C, TState>> start(
    StartOptions options, {
    bool Function()? isCancelled,
  }) async {
    final lost = await _keepSavedRecord(options, isCancelled: isCancelled);
    if (isCancelled?.call() ?? false) {
      return const GameStartCancelled();
    }
    final result = await _startGame.execute(options);
    if (isCancelled?.call() ?? false) {
      return const GameStartCancelled();
    }
    switch (result) {
      case Right(value: final snapshot):
        final readFailure = await _progress.readInitialRecord(
          isStillCurrent: () => !(isCancelled?.call() ?? false),
        );
        if (isCancelled?.call() ?? false) {
          return const GameStartCancelled();
        }
        return GameStarted(
          snapshot: snapshot,
          warningFailure: lost ?? readFailure,
        );
      case Left(value: final error):
        return GameStartFailed(error);
    }
  }

  /// Keeps the record of the saved game that a new one is about to replace
  /// (RN-HL-71, D-221).
  Future<AppFailure?> _keepSavedRecord(
    StartOptions options, {
    bool Function()? isCancelled,
  }) async {
    if (options is! StartNew || !_progress.keepsRecord) return null;
    switch (await _startGame.execute(const ContinueSaved())) {
      case Right(value: final snapshot):
        return _progress.saveRecord(
          snapshot.state,
          powersUsed: snapshot.powersUsed,
          isStillCurrent: () => !(isCancelled?.call() ?? false),
        );
      case Left(value: RuleFailure(code: StartGameUseCase.noSavedGame)):
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Starts [nextOptions] to replace [current], settling [current]'s record if
  /// needed and refreshing the initial record.
  Future<GameReplaceOutcome<C, TState>> replace({
    required StartOptions nextOptions,
    required GameSnapshot<C, TState>? current,
    required void Function() onAccepted,
    bool Function()? isCancelled,
  }) async {
    final result = await _startGame.execute(nextOptions);
    if (isCancelled?.call() ?? false) {
      return const GameReplaceCancelled();
    }
    switch (result) {
      case Right(value: final next):
        onAccepted();
        _leaveWarned = false;
        _progress.resetSessionProgress();
        AppFailure? failure;
        if (current != null && !current.awaitingPayment && !current.isEnded) {
          failure = await _progress.saveRecord(
            current.state,
            powersUsed: current.powersUsed,
            isStillCurrent: () => !(isCancelled?.call() ?? false),
          );
        }
        if (isCancelled?.call() ?? false) {
          return const GameReplaceCancelled();
        }
        final readFailure = await _progress.readInitialRecord(
          isStillCurrent: () => !(isCancelled?.call() ?? false),
        );
        if (isCancelled?.call() ?? false) {
          return const GameReplaceCancelled();
        }
        return GameReplaced(
          snapshot: next,
          warningFailure: failure ?? readFailure,
        );
      case Left(value: final error):
        return GameReplaceFailed(error);
    }
  }

  /// Settles [active]'s record if needed and removes the saved game, warning
  /// once on persistence failure before allowing discard on retry (D-216).
  Future<GameLeaveOutcome> leave({
    required GameSnapshot<C, TState> active,
    required Future<Either<AppFailure, ()>> Function() leaveGame,
    Future<Either<AppFailure, ()>> Function()? discardGame,
    bool Function()? isStillActive,
  }) async {
    if (!(isStillActive?.call() ?? true)) {
      return const GameLeaveCancelled();
    }
    if (!_handlesCompletion && !active.isEnded) {
      final failure = await _progress.saveRecord(
        active.state,
        powersUsed: active.powersUsed,
        isStillCurrent: isStillActive,
      );
      if (!(isStillActive?.call() ?? true)) {
        return const GameLeaveCancelled();
      }
      if (failure != null && !_leaveWarned) {
        _leaveWarned = true;
        return GameLeaveBlocked(failure);
      }
    }
    if (!active.isEnded || !_handlesCompletion) {
      var removal = await leaveGame();
      if (!(isStillActive?.call() ?? true)) {
        return const GameLeaveCancelled();
      }
      if (removal case Left(value: PersistenceFailure())
          when _leaveWarned && !active.awaitingPayment && discardGame != null) {
        removal = await discardGame();
      }
      if (!(isStillActive?.call() ?? true)) {
        return const GameLeaveCancelled();
      }
      if (removal case Left(value: final failure)) {
        _leaveWarned = _progress.keepsRecord && failure is PersistenceFailure;
        return GameLeaveBlocked(failure);
      }
    }
    _leaveWarned = false;
    _progress.resetSessionProgress();
    return const GameLeft();
  }
}
