import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_presentation_models.dart';
import 'game_screen_state.dart';

export 'package:hexa_application/hexa_application.dart'
    show LevelProgressUseCases, RecordUseCases;

/// Translates a power id and target into the variant's move.
typedef PowerMoveOf<TMove> = TMove? Function(String powerId, Object? target);

/// What the screen needs to know about the powers of the game on screen.
typedef GamePowers = ({
  List<PowerSpec> available,
  List<PowerSpec> rescue,
  int used,
  int max,
});

/// The presenter of the game screen: one for the four variants
/// (ARQ-A-08, ARQ-03 §4, T-32, T-38).
///
/// Layer 2 owns the [ActiveGameSession], [GameProgressConsolidator], and
/// [GameLifecycleCoordinator]; this presenter coordinates UI interaction and
/// projects [GameScreenState] from a single emission point.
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
    required ICommandService<StartOptions, GameSnapshot<C, TState>> startGame,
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
    ICommandService<(), ()>? discardGame,
    this._usePower,
    this._powerMoveOf,
    this._undoMove,
    this._redoMove,
    this._continuePlaying,
    this._newGameOptions,
    bool handlesCompletion = false,
    RecordUseCases? record,
    LevelProgressUseCases<TState>? level,
  }) : _discardGame = discardGame, // ignore: prefer_initializing_formals
       _handlesCompletion = handlesCompletion,
       _progress = GameProgressConsolidator<C, TState>(
         record: record,
         level: level,
       ),
       super(GameLoading<C, TMove, TState>()) {
    _lifecycle = GameLifecycleCoordinator<C, TCell, TMove, TState>(
      startGame: startGame,
      progress: _progress,
      handlesCompletion: handlesCompletion,
    );
  }

  final ICommandService<(), bool> _checkOwner;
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

  final GameProgressConsolidator<C, TState> _progress;
  late final GameLifecycleCoordinator<C, TCell, TMove, TState> _lifecycle;

  GameSnapshot<C, TState>? _snapshot;
  Future<void>? _pendingTurn;
  Future<void>? _pendingPause;

  bool _pauseAsked = false;
  bool _leaving = false;
  bool _replacing = false;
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

  /// Starts or continues the game, with its saved record if it keeps one
  /// (RN-HL-70).
  Future<void> start() async {
    final outcome = await _lifecycle.start(
      _options,
      isCancelled: () => isClosed,
    );
    if (isClosed) return;
    switch (outcome) {
      case Right(value: final started):
        await _show(started.snapshot, failure: started.warningFailure);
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
  bool get keepsRecord => _progress.keepsRecord;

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
      final outcome = await _lifecycle.replace(
        nextOptions: options(),
        current: current,
        onAccepted: () {
          _replacing = false;
          _clearSessionView();
          emit(GameLoading<C, TMove, TState>());
        },
        isCancelled: () => isClosed,
      );
      if (isClosed) return true;
      switch (outcome) {
        case GameReplaced(:final snapshot, :final warningFailure):
          await _show(snapshot, failure: warningFailure);
          return true;
        case GameReplaceFailed(:final failure):
          _showFailure(failure);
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
        _emitReady();
      case Left(value: final error):
        _emitReady(notice: GameTurnNotice(failure: error));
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
    _emitReady(snapshot: current.asPaused());
    try {
      final result = await pending;
      if (isClosed || _snapshot?.token != current.token) return;
      switch (result) {
        case Right(value: final next):
          _snapshot = next;
          _emitReady();
        case Left(value: final error):
          _snapshot = current.asPaused();
          _emitReady(notice: GameTurnNotice(failure: error));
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
    _lifecycle.resetLeaveWarning();
    final result = await _resumeGame.execute(());
    if (isClosed || _snapshot?.token != current.token) return;
    switch (result) {
      case Right(value: final next):
        _snapshot = next;
        _emitReady();
      case Left(value: final error):
        _emitReady(notice: GameTurnNotice(failure: error));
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
      final outcome = await _lifecycle.leave(
        active: active,
        removeGame: ({bool discard = false}) =>
            _removeGame(current, discard: discard),
        isStillActive: () => !isClosed && _snapshot?.token == current.token,
      );
      if (isClosed || _snapshot?.token != current.token) return false;
      switch (outcome) {
        case GameLeft():
          _clearSessionView();
          return true;
        case GameLeaveBlocked(:final failure):
          _showFailure(failure);
          return false;
      }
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
          _progress.applyEnding(
            ending: outcome.snapshot.state,
            handlesCompletion: true,
            receipt: outcome.progress,
            completedLevelId: outcome.completedLevelId,
          );
          _emitReady();
          if (!_handlesCompletion) {
            await _refreshRecordAfterEnd(current.token, outcome.snapshot);
          }
        case Left(value: final error):
          _emitReady(notice: GameTurnNotice(failure: error));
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
    _snapshot = snapshot;
    _emitReady(notice: GameTurnNotice(failure: failure));
    if (_pauseAsked) {
      _pauseAsked = false;
      await pause();
    }
  }

  void _clearSessionView() {
    _snapshot = null;
    _previewVersion++;
  }

  void _showFailure(AppFailure failure) {
    if (state is GameReady<C, TMove, TState>) {
      _emitReady(notice: GameTurnNotice(failure: failure), keepPreview: true);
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
    await _runTurn(
      current,
      usePower.execute((powerId: powerId, move: move)),
      serialize: true,
    );
  }

  Future<MoveDisposition> _runTurn(
    GameSnapshot<C, TState> current,
    Future<Either<AppFailure, GameTurnOutcome<C, TState>>> pending, {
    bool serialize = false,
  }) async {
    _previewVersion++;
    final turn = _showTurn(current, pending);
    if (!serialize && !current.supportsPowers && !_handlesCompletion) {
      return turn;
    }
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
        if (ending != null) {
          _progress.applyEnding(
            ending: ending,
            handlesCompletion: _handlesCompletion,
            completionFailure: failure,
            receipt: turn.progress,
            completedLevelId: turn.completedLevelId,
          );
        }
        switch (turn.move) {
          case AcceptedMove(:final events):
            _emitReady(
              notice: GameTurnNotice(events: events, failure: failure),
            );
          case RejectedMove(:final reason, :final events):
            _emitReady(
              notice: GameTurnNotice(events: events, rejection: reason),
            );
        }
        if (ending != null && !_handlesCompletion) {
          await _refreshRecordAfterEnd(current.token, turn.snapshot);
          if (turn.move case AcceptedMove(
            outcome: Victory(canContinue: false),
          )) {
            await _refreshLevelAfterWin(current.token, turn.snapshot);
          }
        }
        return turn.move is RejectedMove
            ? MoveDisposition.rejected
            : MoveDisposition.accepted;
      case Left(value: final error):
        _emitReady(notice: GameTurnNotice(failure: error));
        return MoveDisposition.failed;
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
        _emitReady();
      case Left(value: final error):
        _emitReady(notice: GameTurnNotice(failure: error));
    }
  }

  /// Shows whether [move] would be played, without playing it (D-138).
  Future<void> preview(TMove move) async {
    final current = _snapshot;
    if (current == null ||
        _pendingTurn != null ||
        _leaving ||
        _replacing ||
        _undoing) {
      return;
    }
    final version = ++_previewVersion;
    final result = await _checkMove.execute(move);
    if (isClosed ||
        _snapshot?.token != current.token ||
        version != _previewVersion) {
      return;
    }
    if (state is! GameReady<C, TMove, TState>) return;
    switch (result) {
      case Right(value: final rejection):
        _emitReady(preview: MovePreview(move, rejection: rejection));
      case Left(value: final error):
        _emitReady(notice: GameTurnNotice(failure: error));
    }
  }

  /// Stops showing the preview.
  void clearPreview() {
    _previewVersion++;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState> || screen.preview == null) {
      return;
    }
    _emitReady();
  }

  Future<void> _refreshRecordAfterEnd(
    int token,
    GameSnapshot<C, TState> finished,
  ) async {
    final outcome = await _progress.consolidateRecordAfterEnd(finished);
    if (isClosed || _snapshot?.token != token) return;
    if (state is! GameReady<C, TMove, TState> || !outcome.changed) return;
    _emitReady(
      notice: GameTurnNotice(failure: outcome.failure),
      keepPreview: true,
    );
  }

  Future<void> _refreshLevelAfterWin(
    int token,
    GameSnapshot<C, TState> won,
  ) async {
    final outcome = await _progress.consolidateLevelAfterWin(won);
    if (isClosed || _snapshot?.token != token) return;
    if (state is! GameReady<C, TMove, TState> || !outcome.changed) return;
    _emitReady(
      notice: GameTurnNotice(failure: outcome.failure),
      keepPreview: true,
    );
  }

  /// Single state-projection helper (DRY, T-32, T-38): combines persistent
  /// session and progress state with one-shot turn/UI notices.
  void _emitReady({
    GameSnapshot<C, TState>? snapshot,
    GameTurnNotice<C> notice = const GameTurnNotice(),
    bool keepPreview = false,
    MovePreview<TMove>? preview,
  }) {
    final target = snapshot ?? _snapshot;
    if (target == null) return;
    final resolvedPreview =
        preview ??
        switch (state) {
          GameReady<C, TMove, TState>(preview: final existing)
              when keepPreview =>
            existing,
          _ => null,
        };
    emit(
      GameReady.projected(
        target,
        progress: _progress.state,
        notice: notice,
        preview: resolvedPreview,
      ),
    );
  }

  @override
  Future<void> close() async {
    final pending = _pendingTurn;
    if (pending != null) await pending;
    await _closeGame.execute(());
    return super.close();
  }
}
