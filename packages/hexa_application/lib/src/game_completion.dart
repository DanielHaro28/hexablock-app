import 'package:hexa_engine/hexa_engine.dart';

import 'command_service.dart';
import 'either.dart';
import 'errors.dart';
import 'game_keys.dart';
import 'ports/saved_game_repository.dart';
import 'ports/unit_of_work.dart';
import 'progress.dart';
import 'use_cases/save_progress_use_case.dart';

/// One per playing session. A receipt is published only after commit, so
/// the screen can display the result without submitting a second attempt.
final class GameCompletion<TState> {
  GameCompletion(
    this._games,
    this._key,
    this._unit,
    this._save,
    this._resultOf,
    this._afterSave,
    this._afterSpending,
    this._finish,
  );

  final ISavedGameRepository<TState> _games;
  final SavedGameKey _key;
  final IUnitOfWork _unit;
  final SaveProgressUseCase _save;
  final GameResult? Function(TState, GameOutcome, Duration?) _resultOf;
  final void Function() _afterSave;
  final void Function() _afterSpending;
  final ICommandService<GameResult?, VariantProgress?> _finish;
  AppFailure? _failure;
  AppFailure? get failure => _failure;

  // D-112: the previous board stays durable until the player chooses.
  // Losing the choice must also lose the uncommitted debit.
  Future<RuleFailure?> Function()? _payment;
  bool get awaitingPayment => _payment != null;

  void deferPayment(Future<RuleFailure?> Function() payment) =>
      _payment = payment;

  /// Save the chosen board or settle the score when leaving it. Check
  /// affordability again inside the same transaction as the chosen write.
  Future<Either<AppFailure, ()>> choose(
    TState state, {
    SavedGame<TState>? continuing,
  }) async {
    final payment = _payment;
    final result = await _games.ordered(
      _key,
      () => _unit.runEither<VariantProgress?>(() async {
        if (payment != null) {
          final failure = await payment();
          if (failure != null) return Left(failure);
        }
        final kept = continuing == null
            ? await consolidate(prepare(state, const Defeat()))
            : null;
        await _games.writeImmediately(_key, continuing);
        return Right(kept);
      }),
    );
    if (result case Right(:final value)) {
      _payment = null;
      publish(value);
      if (payment != null) _afterSpending();
    }
    return result.map((_) => ());
  }

  Duration? _activeTime;
  Duration? get activeTime => _activeTime;

  String? _levelId;
  String? get levelId => _levelId;

  /// Freeze the attempt before waiting on storage. Timed games must not
  /// lose a star to the duration of the transaction.
  GameResult? prepare(
    TState state,
    GameOutcome outcome, {
    Duration? activeTime,
  }) {
    _activeTime = activeTime;
    final result = _resultOf(state, outcome, activeTime);
    _levelId = result is LevelCompletedResult ? result.levelId : null;
    return result;
  }

  VariantProgress? _progress;
  VariantProgress? get progress => _progress;

  /// An unpaid victory remains visible even without storage (RNF-35).
  /// In that case the previous attempt remains available after reopening.
  Future<void> finish(
    TState state,
    GameOutcome outcome,
    Duration? activeTime,
  ) async {
    final result = await _finish.execute(
      prepare(state, outcome, activeTime: activeTime),
    );
    switch (result) {
      case Right(:final value):
        publish(value);
      case Left(:final value):
        _failure = value;
    }
  }

  /// A paid move also needs the spend inside this same unit of work.
  Future<VariantProgress?> consolidate(GameResult? result) async {
    return result == null ? null : _save.consolidate(result);
  }

  /// Called after the unit of work succeeds, never on rollback.
  void publish(VariantProgress? kept) {
    _progress = kept;
    if (kept != null) _afterSave();
  }
}
