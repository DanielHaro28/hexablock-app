import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_presentation_models.dart';
import 'game_screen_state.dart';

/// Translates a power id and target into the variant's move.
typedef PowerMoveOf<TMove> = TMove? Function(String powerId, Object? target);

/// What the screen needs to know about the powers of the game on screen.
typedef GamePowers = ({
  List<PowerSpec> available,
  List<PowerSpec> rescue,
  int used,
  int max,
});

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

/// The presenter of the game screen: one for the four variants
/// (ARQ-A-08, ARQ-03 §4, T-32).
///
/// Layer 2 owns the [ActiveGameSession] and engine lifecycle; this presenter
/// holds only the latest immutable [GameSnapshot] and projects it to
/// [GameScreenState].
final class GameCubit<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends Cubit<GameScreenState<C, TMove, TState>> {
  /// A presenter that starts the game with `options`.
  GameCubit({
    required this._checkOwner,
    required this._startGame,
    required this._options,
    required this._applyMove,
    required this._checkMove,
    required this._pauseGame,
    required this._resumeGame,
    required this._leaveGame,
    required this._endRescue,
    required this._closeGame,
    required this._restartOptions,
    required this._readActiveTime,
    this._discardGame,
    this._usePower,
    this._powerMoveOf,
    this._undoMove,
    this._redoMove,
    this._continuePlaying,
    this._newGameOptions,
    this._handlesCompletion = false,
    RecordUseCases? record,
    LevelProgressUseCases<TState>? level,
  }) : assert(
         record == null || level == null,
         'A game keeps a record or its levels, not both',
       ),
       _recordUseCases = record,
       _levelUseCases = level,
       super(GameLoading<C, TMove, TState>());

  final ICommandService<(), bool> _checkOwner;
  final ICommandService<StartOptions, GameSnapshot<C, TState>> _startGame;
  final StartOptions _options;
  final ICommandService<TMove, GameTurnOutcome<C, TState>> _applyMove;
  final ICommandService<TMove, RejectionReason?> _checkMove;
  final ICommandService<(), GameSnapshot<C, TState>> _pauseGame;
  final ICommandService<(), GameSnapshot<C, TState>> _resumeGame;
  final ICommandService<(), ()> _leaveGame;
  final ICommandService<(), ()>? _discardGame;
  final ICommandService<(), EndRescueOutcome<C, TState>> _endRescue;
  final ICommandService<(), ()> _closeGame;
  final Duration? Function() _readActiveTime;
  final ICommandService<UsePower<TMove>, GameTurnOutcome<C, TState>>? _usePower;
  final PowerMoveOf<TMove>? _powerMoveOf;
  final StartOptions Function(String? levelId) _restartOptions;
  final ICommandService<(), GameSnapshot<C, TState>>? _undoMove;
  final ICommandService<(), GameSnapshot<C, TState>>? _redoMove;
  final ICommandService<(), GameSnapshot<C, TState>>? _continuePlaying;
  final StartOptions Function()? _newGameOptions;
  final bool _handlesCompletion;
  final RecordUseCases? _recordUseCases;
  final LevelProgressUseCases<TState>? _levelUseCases;

  GameSnapshot<C, TState>? _snapshot;
  Future<void>? _pendingTurn;
  Future<void>? _pendingPause;

  bool _pauseAsked = false;
  bool _leaving = false;
  bool _replacing = false;
  bool _leaveWarned = false;
  int? _record;
  bool _recordKnown = true;
  bool _newRecord = false;
  LevelAttempt? _bestAttempt;
  bool _undoing = false;
  int _previewVersion = 0;
  bool _startingANewGame = false;
  bool _continuing = false;

  /// Fail closed if the account changed or storage cannot verify it.
  Future<bool> canReturnToGame() async =>
      switch (await _checkOwner.execute(())) {
        Right(value: true) => !isClosed,
        _ => false,
      };

  /// Keeps the record of the saved game that a new one is about to replace
  /// (RN-HL-71, D-221).
  Future<AppFailure?> _keepSavedRecord() async {
    if (_options is! StartNew || _recordUseCases == null) return null;
    switch (await _startGame.execute(const ContinueSaved())) {
      case Right(value: final snapshot):
        return _saveRecord(snapshot.state, powersUsed: snapshot.powersUsed);
      case Left(value: RuleFailure(code: StartGameUseCase.noSavedGame)):
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Starts or continues the game, with its saved record if it keeps one
  /// (RN-HL-70).
  Future<void> start() async {
    final lost = await _keepSavedRecord();
    if (isClosed) return;
    final result = await _startGame.execute(_options);
    if (isClosed) return;
    switch (result) {
      case Right(value: final snapshot):
        await _show(snapshot, failure: lost);
      case Left(value: final error):
        emit(GameNotStarted(error));
    }
  }

  /// The time played in the game on screen, or `null` if there is none or
  /// it does not measure it (RN-COM-52).
  Duration? get activeTime {
    final snapshot = _snapshot;
    if (snapshot == null) return null;
    if (snapshot.isEnded) return snapshot.activeTime;
    return _readActiveTime() ?? snapshot.activeTime;
  }

  /// The powers of the game on screen, or `null` if there is no game or it
  /// plays without them (RN-POD-10, 40).
  GamePowers? get powers {
    final powers = _snapshot?.powers;
    if (powers == null || _usePower == null) return null;
    return (
      available: powers.available,
      rescue: powers.rescue,
      used: powers.used,
      max: powers.max,
    );
  }

  /// Whether the player can ask for a new game from the screen.
  bool get offersNewGame => _newGameOptions != null;

  /// Whether the game keeps a record, which leaving it may beat (RN-HL-71).
  bool get keepsRecord => _recordUseCases != null;

  /// Ends this game and starts a new one (RN-HM-51).
  Future<void> newGame() async {
    final newGameOptions = _newGameOptions;
    if (newGameOptions == null) return;
    await _startAnother(newGameOptions);
  }

  /// Restarts from the pause (NAV-04): a new game, or the same level again
  /// in a game played by levels.
  Future<bool> restart() async {
    final snapshot = _snapshot;
    if (snapshot == null) return true;
    return _startAnother(() => _restartOptions(snapshot.levelId));
  }

  Future<bool> _startAnother(StartOptions Function() options) async {
    if (_pendingTurn != null || _continuing) return false;
    if (_startingANewGame || _leaving) return true;
    _startingANewGame = true;
    _replacing = true;
    try {
      final current = _snapshot;
      final result = await _startGame.execute(options());
      _replacing = false;
      if (isClosed) return true;
      switch (result) {
        case Right(value: final next):
          _leave();
          emit(GameLoading<C, TMove, TState>());
          AppFailure? failure;
          if (current != null && !current.awaitingPayment && !current.isEnded) {
            failure = await _saveRecord(
              current.state,
              powersUsed: current.powersUsed,
            );
          }
          if (isClosed) return true;
          await _show(next, failure: failure);
          return true;
        case Left(value: final error):
          _showFailure(error);
          if (_pauseAsked) {
            _pauseAsked = false;
            await pause();
          }
          return false;
      }
    } finally {
      _replacing = false;
      _startingANewGame = false;
    }
  }

  /// Keeps playing after a victory that allows it (RN-COM-31, RN-HM-51).
  Future<void> continuePlaying() async {
    final current = _snapshot;
    final continuePlaying = _continuePlaying;
    if (current == null ||
        continuePlaying == null ||
        _continuing ||
        _leaving ||
        _replacing ||
        _pendingTurn != null) {
      return;
    }
    _continuing = true;
    final Either<AppFailure, GameSnapshot<C, TState>> result;
    try {
      final choice = continuePlaying.execute(());
      if (_handlesCompletion) _pendingTurn = choice.then<void>((_) {});
      result = await choice;
    } finally {
      if (_handlesCompletion) _pendingTurn = null;
      _continuing = false;
    }
    if (isClosed || _snapshot?.token != current.token) return;
    switch (result) {
      case Right(value: final next):
        _snapshot = next;
        _project();
      case Left(value: final error):
        _project(failure: error);
    }
  }

  /// Pauses the game and writes it (RN-COM-32, 33).
  Future<void> pause() async {
    final current = _snapshot;
    if (current == null || _replacing || _pendingTurn != null) {
      _pauseAsked = true;
      return;
    }
    if (!current.canPause) return;
    _previewVersion++;
    final done = Completer<void>();
    _pendingPause = done.future;
    final pending = _pauseGame.execute(());
    _project(snapshotOverride: current.asPaused());
    try {
      final result = await pending;
      if (isClosed || _snapshot?.token != current.token) return;
      switch (result) {
        case Right(value: final next):
          _snapshot = next;
          _project();
        case Left(value: final error):
          _snapshot = current.asPaused();
          _project(failure: error);
      }
    } finally {
      done.complete();
      if (identical(_pendingPause, done.future)) {
        _pendingPause = null;
      }
    }
  }

  /// Resumes the paused game. Does nothing in any other phase.
  Future<void> resume() async {
    if (_leaving) return;
    _pauseAsked = false;
    final pendingPause = _pendingPause;
    if (pendingPause != null) await pendingPause;
    if (isClosed || _leaving) return;
    final current = _snapshot;
    if (current == null || !current.canResume) return;
    _leaveWarned = false;
    final result = await _resumeGame.execute(());
    if (isClosed || _snapshot?.token != current.token) return;
    switch (result) {
      case Right(value: final next):
        _snapshot = next;
        _project();
      case Left(value: final error):
        _project(failure: error);
    }
  }

  Future<Either<AppFailure, ()>> _removeGame(
    GameSnapshot<C, TState> current, {
    bool discard = false,
  }) async {
    if (isClosed || _snapshot?.token != current.token) {
      return const Left(RuleFailure('game-closed'));
    }
    final command = discard ? (_discardGame ?? _leaveGame) : _leaveGame;
    final removal = command.execute(());
    _pendingTurn = removal.then<void>((_) {});
    try {
      return await removal;
    } finally {
      _pendingTurn = null;
    }
  }

  /// Leaves the game for good: its score is kept as the record if it beats it
  /// (RN-HL-71) and its saved game is removed (RN-COM-35).
  Future<bool> leave() async {
    final current = _snapshot;
    if (current == null) return true;
    if (_leaving || _startingANewGame || _pendingTurn != null || _continuing) {
      return false;
    }
    _leaving = true;
    try {
      if (current.canPause) await pause();
      final active = _snapshot ?? current;
      if (!_handlesCompletion && !active.isEnded) {
        final failure = await _saveRecord(
          active.state,
          powersUsed: active.powersUsed,
        );
        if (isClosed || _snapshot?.token != current.token) return false;
        if (failure != null && !_leaveWarned) {
          _leaveWarned = true;
          _showFailure(failure);
          return false;
        }
      }
      if (!active.isEnded || !_handlesCompletion) {
        var removal = await _removeGame(active);
        if (isClosed || _snapshot?.token != current.token) return false;
        if (removal case Left(value: PersistenceFailure())
            when _leaveWarned &&
                _discardGame != null &&
                !active.awaitingPayment) {
          removal = await _removeGame(active, discard: true);
        }
        if (isClosed || _snapshot?.token != current.token) return false;
        if (removal case Left(value: final failure)) {
          _leaveWarned = keepsRecord && failure is PersistenceFailure;
          _showFailure(failure);
          return false;
        }
      }
      _leave();
      return true;
    } finally {
      _leaving = false;
    }
  }

  /// Ends the current rescue and shows the final score (RN-POD-22).
  Future<void> endRescue() async {
    final current = _snapshot;
    if (current == null ||
        !current.canEndRescue ||
        _pendingTurn != null ||
        _leaving ||
        _replacing) {
      return;
    }
    _previewVersion++;
    final pending = _endRescue.execute(());
    _pendingTurn = pending.then<void>((_) {});
    try {
      final result = await pending;
      if (isClosed || _snapshot?.token != current.token) return;
      switch (result) {
        case Right(value: final outcome):
          _snapshot = outcome.snapshot;
          if (keepsRecord && _recordKnown) {
            _newRecord = outcome.snapshot.state.score > (_record ?? 0);
          }
          _applyProgressReceipt(
            outcome.progress,
            outcome.snapshot.state,
            outcome.completedLevelId,
          );
          _project();
          if (!_handlesCompletion) {
            await _keepRecord(current.token, outcome.snapshot);
          }
        case Left(value: final error):
          _project(failure: error);
      }
    } finally {
      _pendingTurn = null;
      if (_pauseAsked && !isClosed && _snapshot?.token == current.token) {
        _pauseAsked = false;
        await pause();
      }
    }
  }

  Future<void> _show(
    GameSnapshot<C, TState> snapshot, {
    AppFailure? failure,
  }) async {
    final readFailure = await _readRecord();
    if (isClosed) return;
    _snapshot = snapshot;
    _project(failure: failure ?? readFailure);
    if (_pauseAsked) {
      _pauseAsked = false;
      await pause();
    }
  }

  void _leave() {
    _snapshot = null;
    _leaveWarned = false;
    _newRecord = false;
    _bestAttempt = null;
    _previewVersion++;
  }

  void _showFailure(AppFailure failure) {
    final screen = state;
    if (screen is GameReady<C, TMove, TState>) {
      _project(failure: failure, preview: screen.preview);
    } else {
      emit(GameNotStarted(failure));
    }
  }

  /// Plays [move]. Does nothing before the game started.
  Future<void> submit(TMove move) async {
    await submitWithResult(move);
  }

  /// Reports only this input, even if the next gesture arrives immediately.
  Future<MoveDisposition> submitWithResult(TMove move) async {
    final current = _snapshot;
    if (current == null ||
        _pendingTurn != null ||
        ((current.supportsPowers || _handlesCompletion) &&
            (_leaving || _replacing || _undoing))) {
      return MoveDisposition.ignored;
    }
    return _runTurn(current, _applyMove.execute(move));
  }

  /// Plays the paid move built by this variant for [powerId] and [target].
  Future<void> usePower(String powerId, [Object? target]) async {
    final current = _snapshot;
    final usePower = _usePower;
    if (current == null ||
        usePower == null ||
        _pendingTurn != null ||
        _leaving ||
        _replacing ||
        _undoing) {
      return;
    }
    final move = _powerMoveOf?.call(powerId, target);
    if (move == null) return;
    await _runTurn(current, usePower.execute((powerId: powerId, move: move)));
  }

  Future<MoveDisposition> _runTurn(
    GameSnapshot<C, TState> current,
    Future<Either<AppFailure, GameTurnOutcome<C, TState>>> pending,
  ) async {
    _previewVersion++;
    final turn = _showTurn(current, pending);
    if (!current.supportsPowers && !_handlesCompletion) return turn;
    _pendingTurn = turn;
    try {
      return await turn;
    } finally {
      _pendingTurn = null;
      if (_pauseAsked && !isClosed && _snapshot?.token == current.token) {
        _pauseAsked = false;
        await pause();
      }
    }
  }

  Future<MoveDisposition> _showTurn(
    GameSnapshot<C, TState> current,
    Future<Either<AppFailure, GameTurnOutcome<C, TState>>> pending,
  ) async {
    final result = await pending;
    if (isClosed || _snapshot?.token != current.token) {
      return MoveDisposition.ignored;
    }
    switch (result) {
      case Right(value: final turn):
        _snapshot = turn.snapshot;
        final ending = switch (turn.move) {
          AcceptedMove(
            :final state,
            outcome: Defeat(canRescue: false) || Victory(canContinue: false),
          ) =>
            state,
          _ => null,
        };
        final failure = ending == null ? null : turn.completionFailure;
        if (ending != null && keepsRecord) {
          _newRecord =
              failure == null && _recordKnown && ending.score > (_record ?? 0);
        }
        if (ending != null && _handlesCompletion) {
          _applyProgressReceipt(turn.progress, ending, turn.completedLevelId);
        }
        switch (turn.move) {
          case AcceptedMove(:final events):
            _project(events: events, failure: failure);
          case RejectedMove(:final reason, :final events):
            _project(events: events, rejection: reason);
        }
        if (ending != null && !_handlesCompletion) {
          await _keepRecord(current.token, turn.snapshot);
        }
        if (!_handlesCompletion) {
          if (turn.move case AcceptedMove(
            outcome: Victory(canContinue: false),
          )) {
            await _keepLevel(current.token, turn.snapshot);
          }
        }
        return turn.move is RejectedMove
            ? MoveDisposition.rejected
            : MoveDisposition.accepted;
      case Left(value: final error):
        _project(failure: error);
        return MoveDisposition.failed;
    }
  }

  void _applyProgressReceipt(
    VariantProgress? kept,
    TState ending,
    String? completedLevelId,
  ) {
    switch (kept) {
      case HighScoreProgress(:final score):
        _record = score;
        _recordKnown = true;
        if (score != ending.score) _newRecord = false;
      case LevelsProgress(:final levels):
        _bestAttempt = levels[completedLevelId];
      case null:
        break;
    }
  }

  /// Undoes the last turn (RN-COM-60, 61).
  Future<void> undo() => _travel(_undoMove);

  /// Redoes the last undone turn (RN-HF-80).
  Future<void> redo() => _travel(_redoMove);

  Future<void> _travel(
    ICommandService<(), GameSnapshot<C, TState>>? travel,
  ) async {
    final current = _snapshot;
    if (current == null || travel == null || _undoing || _pendingTurn != null) {
      return;
    }
    _undoing = true;
    _previewVersion++;
    final Either<AppFailure, GameSnapshot<C, TState>> result;
    try {
      result = await travel.execute(());
    } finally {
      _undoing = false;
    }
    if (isClosed || _snapshot?.token != current.token) return;
    switch (result) {
      case Right(value: final next):
        _snapshot = next;
        _project();
      case Left(value: final error):
        _project(failure: error);
    }
  }

  /// Shows whether [move] would be played, without playing it (D-138).
  Future<void> preview(TMove move) async {
    if (_snapshot == null || _pendingTurn != null) return;
    final version = ++_previewVersion;
    final result = await _checkMove.execute(move);
    if (isClosed || version != _previewVersion) return;
    if (state is! GameReady<C, TMove, TState>) return;
    switch (result) {
      case Right(value: final rejection):
        _project(preview: MovePreview(move, rejection: rejection));
      case Left(value: final error):
        _project(failure: error);
    }
  }

  /// Stops showing the preview.
  void clearPreview() {
    _previewVersion++;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState> || screen.preview == null) {
      return;
    }
    _project();
  }

  Future<AppFailure?> _readRecord() async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    switch (await useCases.getProgress.execute(useCases.game)) {
      case Right(value: final progress):
        _record = _scoreOf(progress);
        _recordKnown = true;
        return null;
      case Left(value: final error):
        _record = null;
        _recordKnown = false;
        return error;
    }
  }

  Future<void> _keepRecord(int token, GameSnapshot<C, TState> finished) async {
    final before = _record;
    final failure = await _saveRecord(
      finished.state,
      powersUsed: finished.powersUsed,
    );
    if (isClosed || _snapshot?.token != token) return;
    if (failure != null || _record != finished.state.score) _newRecord = false;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    if (failure == null && _record == before) return;
    _project(failure: failure, preview: screen.preview);
  }

  Future<void> _keepLevel(int token, GameSnapshot<C, TState> won) async {
    final useCases = _levelUseCases;
    if (useCases == null) return;
    final completed = useCases
        .resultOf(won.state, won.activeTime)
        .withPowersUsed(won.powersUsed);
    final result = await useCases.saveProgress.execute(completed);
    if (isClosed || _snapshot?.token != token) return;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    switch (result) {
      case Right(value: LevelsProgress(:final levels)):
        _bestAttempt = levels[completed.levelId];
        _project(preview: screen.preview, events: screen.events);
      case Right(value: HighScoreProgress()):
        break;
      case Left(value: final failure):
        _project(failure: failure, preview: screen.preview);
    }
  }

  Future<AppFailure?> _saveRecord(
    TState finished, {
    required int powersUsed,
  }) async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    final result = await useCases.saveProgress.execute(
      HighScoreResult(useCases.game, finished.score, powersUsed: powersUsed),
    );
    switch (result) {
      case Right(value: final progress):
        _record = _scoreOf(progress);
        _recordKnown = true;
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Single projection helper (DRY, T-32): combines persistent session fields
  /// with one-shot turn/UI fields.
  void _project({
    List<GameEvent<C>> events = const [],
    RejectionReason? rejection,
    AppFailure? failure,
    MovePreview<TMove>? preview,
    GameSnapshot<C, TState>? snapshotOverride,
  }) {
    final snapshot = snapshotOverride ?? _snapshot;
    if (snapshot == null) return;
    emit(
      GameReady(
        snapshot,
        events: events,
        rejection: rejection,
        failure: failure,
        preview: preview,
        record: _record,
        recordKnown: _recordKnown,
        newRecord: _newRecord,
        bestAttempt: _bestAttempt,
      ),
    );
  }

  static int? _scoreOf(VariantProgress? progress) => switch (progress) {
    HighScoreProgress(:final score) => score,
    LevelsProgress() || null => null,
  };

  @override
  Future<void> close() async {
    final pending = _pendingTurn;
    if (pending != null) await pending;
    await _closeGame.execute(());
    return super.close();
  }
}
