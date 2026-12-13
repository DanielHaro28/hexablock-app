import 'package:hexa_engine/hexa_engine.dart';

import 'active_game_session.dart';
import 'command_service.dart';
import 'either.dart';
import 'errors.dart';
import 'game_keys.dart';
import 'progress.dart';

/// The use cases of the record of a [game] (RN-HL-70, 71), for a variant
/// that keeps one (D-142).
final class RecordUseCases {
  /// Reads the record of [game] with [getProgress] and keeps a new one with
  /// [saveProgress].
  const RecordUseCases({
    required this.game,
    required this.getProgress,
    required this.saveProgress,
  });

  /// Which variant and cell shape the record belongs to.
  final GameKey game;

  /// Reads the saved record.
  final ICommandService<GameKey, VariantProgress?> getProgress;

  /// Keeps the score of a finished game if it beats the record.
  final ICommandService<GameResult, VariantProgress> saveProgress;
}

/// The use cases that keep a level as completed when the player wins it
/// (RN-COM-73, D-195), for a variant played by levels.
final class LevelProgressUseCases<TState> {
  /// Builds the result of a won game with [resultOf] and keeps it with
  /// [saveProgress].
  const LevelProgressUseCases({
    required this.resultOf,
    required this.saveProgress,
  });

  /// The completed level of the last state of a won game, with the
  /// `activeTime` it took if the game measures it.
  final LevelCompletedResult Function(TState won, Duration? activeTime)
  resultOf;

  /// Keeps the level as completed, with its attempt if it is the best one
  /// (RN-COM-83).
  final ICommandService<GameResult, VariantProgress> saveProgress;
}

/// Immutable progress state for an active game session (D-239, D-258, T-38).
final class GameProgressState {
  /// Creates a progress snapshot for the game screen.
  const GameProgressState({
    this.record,
    this.recordKnown = true,
    this.newRecord = false,
    this.bestAttempt,
  });

  /// Default empty progress state before any record or level receipt arrives.
  static const empty = GameProgressState();

  /// Saved record of the game, or `null` if unknown, absent, or unused.
  final int? record;

  /// Whether the saved record could be read (D-258).
  final bool recordKnown;

  /// Whether the finished game beat the previous known record (D-239).
  final bool newRecord;

  /// Best attempt of the level just won, if any.
  final LevelAttempt? bestAttempt;

  /// Returns a copy of this state with the given fields updated.
  GameProgressState copyWith({
    int? Function()? record,
    bool? recordKnown,
    bool? newRecord,
    LevelAttempt? Function()? bestAttempt,
  }) => GameProgressState(
    record: record != null ? record() : this.record,
    recordKnown: recordKnown ?? this.recordKnown,
    newRecord: newRecord ?? this.newRecord,
    bestAttempt: bestAttempt != null ? bestAttempt() : this.bestAttempt,
  );

  @override
  bool operator ==(Object other) =>
      other is GameProgressState &&
      other.record == record &&
      other.recordKnown == recordKnown &&
      other.newRecord == newRecord &&
      other.bestAttempt == bestAttempt;

  @override
  int get hashCode => Object.hash(record, recordKnown, newRecord, bestAttempt);

  @override
  String toString() =>
      'GameProgressState(record: $record, recordKnown: $recordKnown, '
      'newRecord: $newRecord, bestAttempt: $bestAttempt)';
}

/// Coordinates reading, consolidating, and projecting record and level progress
/// for a game session in Layer 2 (D-221, D-239, D-258, T-38).
final class GameProgressConsolidator<
  C extends Coord,
  TState extends GameState<C, Object>
> {
  /// Creates a consolidator for either [record] or [level] progress.
  GameProgressConsolidator({
    RecordUseCases? record,
    LevelProgressUseCases<TState>? level,
  }) : assert(
         record == null || level == null,
         'A game keeps a record or its levels, not both',
       ),
       _recordUseCases = record,
       _levelUseCases = level;

  final RecordUseCases? _recordUseCases;
  final LevelProgressUseCases<TState>? _levelUseCases;

  GameProgressState _state = GameProgressState.empty;
  int _generation = 0;

  /// Current consolidated progress state.
  GameProgressState get state => _state;

  /// Whether this game keeps a high-score record.
  bool get keepsRecord => _recordUseCases != null;

  /// Clears per-game ending markers while preserving the last known record.
  void resetSessionProgress() {
    _generation++;
    _state = _state.copyWith(newRecord: false, bestAttempt: () => null);
  }

  bool _isStale(int generation, bool Function()? isStillCurrent) =>
      generation != _generation || !(isStillCurrent?.call() ?? true);

  /// Reads the saved record before showing a game (RN-HL-70, D-258).
  Future<AppFailure?> readInitialRecord({
    bool Function()? isStillCurrent,
  }) async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    final generation = _generation;
    final result = await useCases.getProgress.execute(useCases.game);
    if (_isStale(generation, isStillCurrent)) return null;
    switch (result) {
      case Right(value: final progress):
        _state = _state.copyWith(
          record: () => _scoreOf(progress),
          recordKnown: true,
        );
        return null;
      case Left(value: final error):
        _state = _state.copyWith(record: () => null, recordKnown: false);
        return error;
    }
  }

  /// Saves [finished]'s score as a high-score record if it beats the current
  /// one (RN-HL-71).
  Future<AppFailure?> saveRecord(
    TState finished, {
    required int powersUsed,
    bool Function()? isStillCurrent,
  }) async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    final generation = _generation;
    final result = await useCases.saveProgress.execute(
      HighScoreResult(useCases.game, finished.score, powersUsed: powersUsed),
    );
    if (_isStale(generation, isStillCurrent)) return null;
    switch (result) {
      case Right(value: final progress):
        _state = _state.copyWith(
          record: () => _scoreOf(progress),
          recordKnown: true,
        );
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Updates progress flags and receipts when a turn or rescue ends the game.
  void applyEnding({
    required TState ending,
    AppFailure? completionFailure,
    VariantProgress? receipt,
    String? completedLevelId,
  }) {
    if (keepsRecord) {
      final isNewRecord =
          completionFailure == null &&
          _state.recordKnown &&
          ending.score > (_state.record ?? 0);
      _state = _state.copyWith(newRecord: isNewRecord);
    }
    _applyReceipt(receipt, ending, completedLevelId);
  }

  void _applyReceipt(
    VariantProgress? kept,
    TState ending,
    String? completedLevelId,
  ) {
    switch (kept) {
      case HighScoreProgress(:final score):
        _state = _state.copyWith(
          record: () => score,
          recordKnown: true,
          newRecord: score == ending.score ? _state.newRecord : false,
        );
      case LevelsProgress(:final levels):
        _state = _state.copyWith(bestAttempt: () => levels[completedLevelId]);
      case null:
        break;
    }
  }

  /// Consolidates a high-score record after a game ends outside
  /// `ActiveGameSession` completion (legacy `!handlesCompletion` flow).
  Future<({bool changed, AppFailure? failure})> consolidateRecordAfterEnd(
    GameSnapshot<C, TState> finished, {
    bool Function()? isStillCurrent,
  }) async {
    final generation = _generation;
    final beforeRecord = _state.record;
    final beforeNewRecord = _state.newRecord;
    final failure = await saveRecord(
      finished.state,
      powersUsed: finished.powersUsed,
      isStillCurrent: isStillCurrent,
    );
    if (_isStale(generation, isStillCurrent)) {
      return (changed: false, failure: null);
    }
    if (failure != null || _state.record != finished.state.score) {
      _state = _state.copyWith(newRecord: false);
    }
    final changed =
        failure != null ||
        _state.record != beforeRecord ||
        _state.newRecord != beforeNewRecord;
    return (changed: changed, failure: failure);
  }

  /// Consolidates a won level after a game ends outside `ActiveGameSession`
  /// completion (legacy `!handlesCompletion` flow).
  Future<({bool changed, AppFailure? failure})> consolidateLevelAfterWin(
    GameSnapshot<C, TState> won, {
    bool Function()? isStillCurrent,
  }) async {
    final useCases = _levelUseCases;
    if (useCases == null) return (changed: false, failure: null);
    final generation = _generation;
    final completed = useCases
        .resultOf(won.state, won.activeTime)
        .withPowersUsed(won.powersUsed);
    final result = await useCases.saveProgress.execute(completed);
    if (_isStale(generation, isStillCurrent)) {
      return (changed: false, failure: null);
    }
    switch (result) {
      case Right(value: LevelsProgress(:final levels)):
        _state = _state.copyWith(bestAttempt: () => levels[completed.levelId]);
        return (changed: true, failure: null);
      case Right(value: HighScoreProgress()):
        return (changed: false, failure: null);
      case Left(value: final failure):
        return (changed: true, failure: failure);
    }
  }

  static int? _scoreOf(VariantProgress? progress) => switch (progress) {
    HighScoreProgress(:final score) => score,
    LevelsProgress() || null => null,
  };
}
