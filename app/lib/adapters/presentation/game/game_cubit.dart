import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

import 'game_screen_state.dart';

/// Builds the move use case of a session, already wrapped by its aspects.
typedef ApplyMoveFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<TMove, MoveResult<C, TState>> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the paid move use case of a session.
typedef UsePowerFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<UsePower<TMove>, MoveResult<C, TState>> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Translates a power id and target into the variant's move.
typedef PowerMoveOf<TMove> = TMove? Function(String powerId, Object? target);

/// What the screen needs to know about the powers of the game on screen.
typedef GamePowers = ({
  List<PowerSpec> available,
  List<PowerSpec> rescue,
  int used,
  int max,
});

/// Builds the check use case of a session (D-138), already wrapped by its
/// aspects.
typedef CheckMoveFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<TMove, RejectionReason?> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the undo use case of a session (RN-COM-60), already wrapped by
/// its aspects.
typedef UndoMoveFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<(), TState> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the redo use case of a session (RN-HF-80), already wrapped by
/// its aspects.
typedef RedoMoveFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<(), TState> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the use case that keeps playing after a victory (RN-COM-31),
/// already wrapped by its aspects.
typedef ContinuePlayingFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<(), GamePhase> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the use case that pauses the game and writes it (RN-COM-33),
/// already wrapped by its aspects.
typedef PauseGameFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<(), GamePhase> Function(
  GameSession<C, TCell, TMove, TState> session,
);

/// Builds the use case that resumes a paused game, already wrapped by its
/// aspects.
typedef ResumeGameFor<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = ICommandService<(), GamePhase> Function(
  GameSession<C, TCell, TMove, TState> session,
);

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
///
/// The presenter does not know the variant: [resultOf] says what the
/// victory is worth, with the level, its attempt and the variant's rule of
/// the best attempt (D-230).
final class LevelProgressUseCases<TState> {
  /// Builds the result of a won game with [resultOf] and keeps it with
  /// [saveProgress].
  const LevelProgressUseCases({
    required this.resultOf,
    required this.saveProgress,
  });

  /// The completed level of the last state of a won game, with the
  /// `activeTime` it took if the game measures it: the time is not part of
  /// the state (D-106).
  final LevelCompletedResult Function(TState won, Duration? activeTime)
  resultOf;

  /// Keeps the level as completed, with its attempt if it is the best one
  /// (RN-COM-83).
  final ICommandService<GameResult, VariantProgress> saveProgress;
}

/// The presenter of the game screen: one for the four variants
/// (ARQ-A-08, ARQ-03 §4).
///
/// It starts the game with [StartGameUseCase] and plays each move with the
/// [ApplyMoveUseCase] of that session, built by `applyMoveFor` once the
/// session exists. While the player drags a move, [preview] asks the
/// [CheckMoveUseCase] built by `checkMoveFor` whether it would be played
/// (D-138). A variant that keeps a record gives its [RecordUseCases]: the
/// record is read when the game starts and kept when it ends (RN-HL-70, 71).
/// The player can also [pause] and [resume] it, [restart] it or [leave] it
/// (NAV-04). A variant played by levels gives its [LevelProgressUseCases]:
/// the level is kept as completed when the player wins it (RN-COM-73,
/// D-195). It shows what the use cases return and holds no rules.
final class GameCubit<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends Cubit<GameScreenState<C, TMove, TState>> {
  /// A presenter that starts the game with `options`.
  ///
  /// A game keeps its [record] or its [level]s, never both: they are two
  /// shapes of the progress of one game (D-142, D-195). An assert checks
  /// it while debugging and in the tests.
  GameCubit({
    required this._checkOwner,
    required this._startGame,
    required this._options,
    required this._applyMoveFor,
    required this._checkMoveFor,
    required this._pauseGameFor,
    required this._resumeGameFor,
    required this._leaveGameFor,
    required this._restartOptions,
    this._completionFor,
    this._discardGameFor,
    this._usePowerFor,
    this._powerMoveOf,
    this._undoMoveFor,
    this._redoMoveFor,
    this._continuePlayingFor,
    this._newGameOptions,
    RecordUseCases? record,
    LevelProgressUseCases<TState>? level,
  }) : assert(
         record == null || level == null,
         'A game keeps a record or its levels, not both',
       ),
       _recordUseCases = record,
       _levelUseCases = level,
       super(GameLoading<C, TMove, TState>());

  final ICommandService<StartOptions, GameSession<C, TCell, TMove, TState>>
  _startGame;
  final StartOptions _options;
  final ICommandService<(), bool> _checkOwner;
  final ApplyMoveFor<C, TCell, TMove, TState> _applyMoveFor;
  final CheckMoveFor<C, TCell, TMove, TState> _checkMoveFor;
  final PauseGameFor<C, TCell, TMove, TState> _pauseGameFor;
  final ResumeGameFor<C, TCell, TMove, TState> _resumeGameFor;

  /// Removes the saved game of the game the player leaves.
  final ICommandService<(), ()> Function(
    GameSession<C, TCell, TMove, TState> session,
  )
  _leaveGameFor;
  final ICommandService<(), ()> Function(GameSession<C, TCell, TMove, TState>)?
  _discardGameFor;
  final GameCompletion<TState> Function(GameSession<C, TCell, TMove, TState>)?
  _completionFor;
  final UsePowerFor<C, TCell, TMove, TState>? _usePowerFor;
  final PowerMoveOf<TMove>? _powerMoveOf;
  ICommandService<UsePower<TMove>, MoveResult<C, TState>>? _usePower;
  Future<void>? _pendingTurn;

  /// How the game starts again, on the level `levelId` if it has levels.
  final StartOptions Function(String? levelId) _restartOptions;
  final UndoMoveFor<C, TCell, TMove, TState>? _undoMoveFor;
  final RedoMoveFor<C, TCell, TMove, TState>? _redoMoveFor;
  final ContinuePlayingFor<C, TCell, TMove, TState>? _continuePlayingFor;

  /// How a new game starts when the player asks for one, or `null` if the
  /// screen offers none.
  final StartOptions Function()? _newGameOptions;
  final RecordUseCases? _recordUseCases;
  final LevelProgressUseCases<TState>? _levelUseCases;

  GameSession<C, TCell, TMove, TState>? _session;
  ICommandService<TMove, MoveResult<C, TState>>? _applyMove;
  ICommandService<TMove, RejectionReason?>? _checkMove;
  ICommandService<(), TState>? _undoMove;
  ICommandService<(), TState>? _redoMove;
  ICommandService<(), GamePhase>? _continuePlaying;
  ICommandService<(), GamePhase>? _pauseGame;
  ICommandService<(), GamePhase>? _resumeGame;

  /// Whether a pause came while no game was on screen yet, so the next one
  /// shows paused (RN-COM-32).
  bool _pauseAsked = false;

  /// Whether leaving is on its way, so a second tap does not leave twice.
  bool _leaving = false;

  // While the game that replaces this one is being created: its saved game
  // is already gone, so a pause waits for the new one (RN-COM-35).
  bool _replacing = false;

  /// Whether the player was already told that the record could not be saved
  /// when leaving: asking again leaves anyway (D-216).
  bool _leaveWarned = false;

  /// The saved record, as the screen shows it (RN-HL-70).
  int? _record;

  /// Whether [_record] is the saved one: `false` while the record could not
  /// be read, so the screen promises no new record (D-258).
  bool _recordKnown = true;

  /// Whether the game that just ended beat the record it had (D-239).
  bool _newRecord = false;

  /// The best attempt of the level just won, once saved (RN-HF-71).
  LevelAttempt? _bestAttempt;

  /// Whether an undo or a redo is on its way, so a second tap does not undo
  /// again or show that there is nothing left to undo.
  bool _undoing = false;

  /// Grows with every preview, clear and move, so the answer of a preview
  /// that was overtaken is dropped.
  int _previewVersion = 0;

  /// Whether a new game is on its way, so a second tap does not start
  /// another one.
  bool _startingANewGame = false;

  /// Whether keeping playing is on its way, so a second tap does not show
  /// that the game cannot continue.
  bool _continuing = false;

  /// Fail closed if the account changed or storage cannot verify it.
  Future<bool> canReturnToGame() async =>
      switch (await _checkOwner.execute(())) {
        Right(value: true) => !isClosed,
        _ => false,
      };

  /// Keeps the record of the saved game that a new one is about to replace
  /// (RN-HL-71, D-221): the home offers «New game» over an unfinished one.
  /// The new game starts even if this fails; the failure is returned.
  Future<AppFailure?> _keepSavedRecord() async {
    if (_options is! StartNew || _recordUseCases == null) return null;
    switch (await _startGame.execute(const ContinueSaved())) {
      case Right(value: final session):
        final failure = await _saveRecord(session, session.engine.state);
        await session.engine.close();
        return failure;
      case Left(value: RuleFailure(code: StartGameUseCase.noSavedGame)):
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Starts or continues the game, with its saved record if it keeps one
  /// (RN-HL-70).
  ///
  /// A record that cannot be read does not stop the game: it starts without
  /// it and shows the failure (RNF-35).
  Future<void> start() async {
    final lost = await _keepSavedRecord();
    if (isClosed) return;
    final result = await _startGame.execute(_options);
    if (isClosed) {
      if (result case Right(:final value)) await value.engine.close();
      return;
    }
    switch (result) {
      case Right(value: final session):
        await _show(session, failure: lost);
      case Left(value: final error):
        emit(GameNotStarted(error));
    }
  }

  /// The time played in the game on screen, or `null` if there is none or
  /// it does not measure it (RN-COM-52). It runs on its own, so the screen
  /// reads it as often as it redraws it.
  Duration? get activeTime {
    final session = _session;
    if (session == null) return null;
    if (_ended(session.engine.phase)) {
      return _completionFor?.call(session).activeTime ??
          session.timer?.activeTime;
    }
    return session.timer?.activeTime;
  }

  /// The powers of the game on screen, or `null` if there is no game or it
  /// plays without them (RN-POD-10, 40).
  GamePowers? get powers {
    final session = _session;
    final powers = session?.powers;
    if (session == null || powers == null || _usePower == null) return null;
    final state = session.engine.state;
    final max = powers.maxPowers(state);
    if (max <= 0) return null;
    return (
      available: powers.availablePowers(state),
      rescue: powers.rescuePowers(state),
      used: powers.powersUsed(state),
      max: max,
    );
  }

  /// Whether the player can ask for a new game from the screen.
  bool get offersNewGame => _newGameOptions != null;

  /// Whether the game keeps a record, which leaving it may beat (RN-HL-71).
  bool get keepsRecord => _recordUseCases != null;

  /// Ends this game and starts a new one (RN-HM-51). Does nothing if the
  /// screen offers no new game, or while a new game is already on its way
  /// (a second tap).
  ///
  /// The new game is created first: if it cannot start, the player stays in
  /// this game and the failure is shown (RNF-35). Once it exists, this game
  /// ends: its score is kept as the record if it beats it (RN-HM-70; a game
  /// that had already ended kept it with its last move), and the new game is
  /// shown with the record, or with why it could not be saved. An answer of
  /// this game that arrives after that is dropped.
  Future<void> newGame() async {
    final newGameOptions = _newGameOptions;
    if (newGameOptions == null) return;
    await _startAnother(newGameOptions);
  }

  /// Restarts from the pause (NAV-04): a new game, or the same level again
  /// in a game played by levels. This game ends as in [newGame].
  ///
  /// Returns `false` if the new game could not start: the player stays in
  /// this one, and the pause says so (D-259).
  Future<bool> restart() async {
    final session = _session;
    if (session == null) return true;
    final levelId = switch (session.engine.state) {
      ILevelBased(:final levelId) => levelId,
      _ => null,
    };
    return _startAnother(() => _restartOptions(levelId));
  }

  /// Ends this game and starts the one of [options], as [newGame] says.
  /// Returns `false` only if the new game could not start.
  Future<bool> _startAnother(StartOptions Function() options) async {
    if (_pendingTurn != null || _continuing) return false;
    if (_startingANewGame || _leaving) return true;
    _startingANewGame = true;
    _replacing = true;
    try {
      final current = _session;
      final pendingChoice =
          current != null &&
          (_completionFor?.call(current).awaitingPayment ?? false);
      final requested = options();
      final next = pendingChoice && requested is StartNew
          ? StartNew(
              requested.newGame,
              beforeReplace: () => _removeGame(current),
            )
          : requested;
      final result = await _startGame.execute(next);
      _replacing = false;
      if (isClosed) {
        if (result case Right(:final value)) await value.engine.close();
        return true;
      }
      switch (result) {
        case Right(value: final session):
          final old = _session;
          _leave();
          emit(GameLoading<C, TMove, TState>());
          AppFailure? failure;
          if (old != null) {
            if (!pendingChoice && !_ended(old.engine.phase)) {
              failure = await _saveRecord(old, old.engine.state);
            }
            await old.engine.close();
          }
          if (isClosed) {
            await session.engine.close();
            return true;
          }
          await _show(session, failure: failure);
          return true;
        case Left(value: final error):
          _showFailure(error);
          // The game stays, so a pause asked meanwhile is for it.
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
  /// Does nothing before the game started, or while the first tap is on its
  /// way (a second tap).
  Future<void> continuePlaying() async {
    final session = _session;
    final continuePlaying = _continuePlaying;
    if (session == null ||
        continuePlaying == null ||
        _continuing ||
        _leaving ||
        _replacing ||
        _pendingTurn != null) {
      return;
    }
    _continuing = true;
    final Either<AppFailure, GamePhase> result;
    try {
      final choice = continuePlaying.execute(());
      if (_completionFor != null) _pendingTurn = choice.then<void>((_) {});
      result = await choice;
    } finally {
      if (_completionFor != null) _pendingTurn = null;
      _continuing = false;
    }
    if (isClosed || !identical(_session, session)) return;
    final engine = session.engine;
    emit(switch (result) {
      Right(value: final phase) => GameReady(
        engine.state,
        phase,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
      ),
    });
  }

  /// Pauses the game and writes it (RN-COM-32, 33). The pause shows at once;
  /// if the game cannot be written, it stays paused and shows the failure.
  /// A pause asked while a game is starting applies when it shows. Does
  /// nothing once the game ended or the player left it.
  Future<void> pause() async {
    final session = _session;
    final pauseGame = _pauseGame;
    if (session == null ||
        pauseGame == null ||
        _replacing ||
        _pendingTurn != null) {
      // Also reached after leave(), where nothing reads it: the screen closes.
      _pauseAsked = true;
      return;
    }
    final phase = session.engine.phase;
    if (phase.onPause() is! PausedPhase) return;
    _previewVersion++;
    await _changePhase(session, pauseGame);
  }

  /// Resumes the paused game. Does nothing in any other phase.
  Future<void> resume() async {
    // Nothing brings back a game the player is leaving (D-216).
    if (_leaving) return;
    _pauseAsked = false;
    final session = _session;
    final resumeGame = _resumeGame;
    if (session == null || resumeGame == null) return;
    if (session.engine.phase is! PausedPhase) return;
    _leaveWarned = false;
    await _changePhase(session, resumeGame);
  }

  Future<Either<AppFailure, ()>> _removeGame(
    GameSession<C, TCell, TMove, TState> session, {
    bool discard = false,
  }) async {
    // A pause or replacement validation may have outlived the screen.
    if (isClosed || session.engine.isClosed || !identical(_session, session)) {
      return const Left(RuleFailure('game-closed'));
    }
    final command = discard
        ? _discardGameFor!(session)
        : _leaveGameFor(session);
    final removal = command.execute(());
    _pendingTurn = removal.then<void>((_) {});
    try {
      return await removal;
    } finally {
      _pendingTurn = null;
    }
  }

  /// Leaves the game for good: its score is kept as the record if it beats it
  /// (RN-HL-71) and its saved game is removed (RN-COM-35). Returns whether the
  /// screen may close. A game still being played is paused first, and once
  /// left it takes no more moves or pauses, so it cannot be saved again.
  ///
  /// If the record cannot be saved, the first time it returns `false` and
  /// shows the failure; asking again leaves anyway (D-216).
  Future<bool> leave() async {
    final session = _session;
    if (session == null) return true;
    if (_leaving || _startingANewGame || _pendingTurn != null || _continuing) {
      return false;
    }
    _leaving = true;
    try {
      if (session.engine.phase.acceptsMoves) await pause();
      if (_completionFor == null && !_ended(session.engine.phase)) {
        final failure = await _saveRecord(session, session.engine.state);
        if (isClosed || !identical(_session, session)) return false;
        if (failure != null && !_leaveWarned) {
          _leaveWarned = true;
          _showFailure(failure);
          return false;
        }
      }
      // A committed terminal turn already removed its own saved game.
      if (!_ended(session.engine.phase) || _completionFor == null) {
        var removal = await _removeGame(session);
        if (isClosed || !identical(_session, session)) return false;
        // D-216: after the warning, retry the record first. An explicit
        // second exit may discard it, but never bypass an outstanding debit.
        if (removal case Left(value: PersistenceFailure())
            when _leaveWarned &&
                _discardGameFor != null &&
                !(_completionFor?.call(session).awaitingPayment ?? false)) {
          removal = await _removeGame(session, discard: true);
        }
        if (isClosed || !identical(_session, session)) return false;
        if (removal case Left(value: final failure)) {
          _leaveWarned = keepsRecord && failure is PersistenceFailure;
          _showFailure(failure);
          return false;
        }
      }
      // Let go of the game, so a late pause cannot save it again.
      _leave();
      await session.engine.close();
      return true;
    } finally {
      _leaving = false;
    }
  }

  /// Ends the current rescue and shows the final score (RN-POD-22).
  Future<void> endRescue() async {
    final session = _session;
    if (session == null ||
        session.engine.phase is! RescuePhase ||
        _pendingTurn != null ||
        _leaving ||
        _replacing) {
      return;
    }
    final finish = _leaveGameFor(session).execute(());
    await _runTurn(
      session,
      finish.then(
        (result) => result.map<MoveResult<C, TState>>(
          (_) => AcceptedMove(session.engine.state, const [], const Defeat()),
        ),
      ),
    );
  }

  /// Runs [change], a pause or a resume, and shows the phase of [session] as
  /// soon as it is asked: the use case changes it before its first await.
  Future<void> _changePhase(
    GameSession<C, TCell, TMove, TState> session,
    ICommandService<(), GamePhase> change,
  ) async {
    final pending = change.execute(());
    _showPhase(session);
    final result = await pending;
    if (isClosed || !identical(_session, session)) return;
    switch (result) {
      // Shown above: showing it again would drop what the screen got while
      // the game was being written.
      case Right(value: final phase):
        if (state case GameReady(phase: final shown) when shown != phase) {
          _showPhase(session);
        }
      case Left(value: final error):
        _showPhase(session, failure: error);
    }
  }

  void _showPhase(
    GameSession<C, TCell, TMove, TState> session, {
    AppFailure? failure,
  }) => emit(
    GameReady(
      session.engine.state,
      session.engine.phase,
      failure: failure,
      record: _record,
      recordKnown: _recordKnown,
      canUndo: _canUndo,
      canRedo: _canRedo,
      undoSteps: _undoSteps,
    ),
  );

  /// Shows [session], with its saved record (RN-HL-70) and [failure], if
  /// something before it failed.
  ///
  /// A record that cannot be read does not stop the game: it starts without
  /// it and shows the failure (RNF-35).
  Future<void> _show(
    GameSession<C, TCell, TMove, TState> session, {
    AppFailure? failure,
  }) async {
    final readFailure = await _readRecord();
    if (isClosed) {
      await session.engine.close();
      return;
    }
    _session = session;
    _applyMove = _applyMoveFor(session);
    _usePower = _usePowerFor?.call(session);
    _checkMove = _checkMoveFor(session);
    // Only a game that can undo gets the use case and the button (D-33).
    _undoMove = session.undo == null ? null : _undoMoveFor?.call(session);
    _redoMove = session.undo == null ? null : _redoMoveFor?.call(session);
    _continuePlaying = _continuePlayingFor?.call(session);
    _pauseGame = _pauseGameFor(session);
    _resumeGame = _resumeGameFor(session);
    emit(
      GameReady(
        session.engine.state,
        session.engine.phase,
        failure: failure ?? readFailure,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
      ),
    );
    if (_pauseAsked) {
      _pauseAsked = false;
      await pause();
    }
  }

  /// Lets go of the game on screen: its use cases and its previews.
  void _leave() {
    _session = null;
    _applyMove = null;
    _usePower = null;
    _checkMove = null;
    _undoMove = null;
    _redoMove = null;
    _continuePlaying = null;
    _pauseGame = null;
    _resumeGame = null;
    _leaveWarned = false;
    _newRecord = false;
    _bestAttempt = null;
    _previewVersion++;
  }

  /// Shows [failure] on the game on screen, which goes on, or as the reason
  /// no game started.
  void _showFailure(AppFailure failure) {
    final screen = state;
    emit(switch (screen) {
      GameReady() => GameReady(
        screen.state,
        screen.phase,
        failure: failure,
        record: screen.record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: _newRecord,
        bestAttempt: _bestAttempt,
      ),
      _ => GameNotStarted(failure),
    });
  }

  /// Plays [move]. Does nothing before the game started.
  ///
  /// Terminal turns commit their result before publication. The pending
  /// turn outlives a request to close the screen.
  Future<void> submit(TMove move) async {
    final session = _session;
    final applyMove = _applyMove;
    if (session == null ||
        applyMove == null ||
        _pendingTurn != null ||
        ((session.powers != null || _completionFor != null) &&
            (_leaving || _replacing || _undoing))) {
      return;
    }
    await _runTurn(session, applyMove.execute(move));
  }

  /// Plays the paid move built by this variant for [powerId] and [target].
  Future<void> usePower(String powerId, [Object? target]) async {
    final session = _session;
    final usePower = _usePower;
    if (session == null ||
        usePower == null ||
        _pendingTurn != null ||
        _leaving ||
        _replacing ||
        _undoing) {
      return;
    }
    final move = _powerMoveOf?.call(powerId, target);
    if (move == null) return;
    await _runTurn(session, usePower.execute((powerId: powerId, move: move)));
  }

  Future<void> _runTurn(
    GameSession<C, TCell, TMove, TState> session,
    Future<Either<AppFailure, MoveResult<C, TState>>> pending,
  ) async {
    _previewVersion++;
    final turn = _showTurn(session, pending);
    if (session.powers == null && _completionFor == null) return turn;
    _pendingTurn = turn;
    try {
      await turn;
    } finally {
      _pendingTurn = null;
      if (_pauseAsked && !isClosed && identical(_session, session)) {
        _pauseAsked = false;
        await pause();
      }
    }
  }

  Future<void> _showTurn(
    GameSession<C, TCell, TMove, TState> session,
    Future<Either<AppFailure, MoveResult<C, TState>>> pending,
  ) async {
    final result = await pending;
    if (isClosed || !identical(_session, session)) return;
    final engine = session.engine;
    // The score of a game that this move ends, or `null` if it goes on.
    final ending = switch (result) {
      Right(
        value: AcceptedMove(
          :final state,
          outcome: Defeat(canRescue: false) || Victory(canContinue: false),
        ),
      ) =>
        state,
      _ => null,
    };
    final failure = ending == null
        ? null
        : _completionFor?.call(session).failure;
    // Compare against the score read at the start (D-239, D-258).
    if (ending != null && keepsRecord) {
      _newRecord =
          failure == null && _recordKnown && ending.score > (_record ?? 0);
    }
    emit(switch (result) {
      Right(value: AcceptedMove(:final state, :final events)) => GameReady(
        state,
        engine.phase,
        events: events,
        failure: failure,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: _newRecord,
      ),
      Right(value: RejectedMove(:final reason, :final events)) => GameReady(
        engine.state,
        engine.phase,
        events: events,
        rejection: reason,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: _newRecord,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: _newRecord,
      ),
    });
    if (ending != null && _completionFor != null) {
      // The turn has already committed. Display its receipt even if a
      // profile change would make a fresh progress read point elsewhere.
      final kept = _completionFor(session).progress;
      final screen = state;
      if (screen is! GameReady<C, TMove, TState>) return;
      switch (kept) {
        case HighScoreProgress(:final score):
          _record = score;
          _recordKnown = true;
          if (score != ending.score) _newRecord = false;
        case LevelsProgress(:final levels):
          _bestAttempt = levels[_completionFor(session).levelId];
        case null:
          return;
      }
      _showAgain(screen, failure: null, events: screen.events);
      return;
    }
    if (ending != null) await _keepRecord(session, ending);
    // Only a victory that ends the game completes the level: one that lets
    // the player go on (RN-COM-31) is not a level's, so a game never saves
    // two attempts. A failure to save it shows over the record's, if both
    // failed: the player sees one, and the next save tries again.
    if (result case Right(
      value: AcceptedMove(:final state, outcome: Victory(canContinue: false)),
    )) {
      await _keepLevel(session, state);
    }
  }

  /// Undoes the last turn (RN-COM-60, 61). Does nothing before the game
  /// started or if the game cannot undo.
  ///
  /// The restored game is shown; if there was nothing to undo, the game
  /// stays as it is and the failure is shown (RNF-35). A tap while an undo
  /// or a redo is on its way is ignored.
  Future<void> undo() => _travel(_undoMove);

  /// Redoes the last undone turn (RN-HF-80). Does nothing before the game
  /// started or if the game cannot redo; otherwise it works as [undo].
  Future<void> redo() => _travel(_redoMove);

  /// Runs [travel], the undo or the redo, and shows the game it restored.
  Future<void> _travel(ICommandService<(), TState>? travel) async {
    final session = _session;
    if (session == null || travel == null || _undoing || _pendingTurn != null) {
      return;
    }
    _undoing = true;
    _previewVersion++;
    final Either<AppFailure, TState> result;
    try {
      result = await travel.execute(());
    } finally {
      _undoing = false;
    }
    if (isClosed || !identical(_session, session)) return;
    final engine = session.engine;
    emit(switch (result) {
      Right(value: final state) => GameReady(
        state,
        engine.phase,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
      ),
    });
  }

  /// Shows whether [move] would be played, without playing it (D-138). It
  /// does nothing before the game started.
  ///
  /// The game, its phase and its board stay as they are. The events, the
  /// rejection and the failure of the last move are not shown again, so the
  /// screen does not replay them.
  ///
  /// The answer is about the engine's state and is shown on the last state
  /// emitted, and both agree: a [submit] started after this call drops its
  /// answer, and the engine plays a [submit] started before it as soon as it
  /// is called, whose state is emitted first because [ApplyMoveUseCase] only
  /// takes microtasks (it does not wait for the save). An aspect that waits
  /// for real work would break this; then the preview must be checked
  /// against the emitted state. The record that [submit] keeps after a game
  /// ends is shown later, on the last state emitted, and keeps its preview.
  Future<void> preview(TMove move) async {
    final checkMove = _checkMove;
    if (checkMove == null || _pendingTurn != null) return;
    final version = ++_previewVersion;
    final result = await checkMove.execute(move);
    if (isClosed || version != _previewVersion) return;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    emit(switch (result) {
      Right(value: final rejection) => GameReady(
        screen.state,
        screen.phase,
        preview: MovePreview(move, rejection: rejection),
        record: screen.record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: screen.newRecord,
        bestAttempt: screen.bestAttempt,
      ),
      Left(value: final error) => GameReady(
        screen.state,
        screen.phase,
        failure: error,
        record: screen.record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: screen.newRecord,
        bestAttempt: screen.bestAttempt,
      ),
    });
  }

  /// Stops showing the preview: the player let go of the move or took it
  /// away from the board.
  void clearPreview() {
    _previewVersion++;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState> || screen.preview == null) {
      return;
    }
    emit(
      GameReady(
        screen.state,
        screen.phase,
        record: screen.record,
        recordKnown: _recordKnown,
        canUndo: _canUndo,
        canRedo: _canRedo,
        undoSteps: _undoSteps,
        newRecord: screen.newRecord,
        bestAttempt: screen.bestAttempt,
      ),
    );
  }

  /// Reads the saved record into [_record]; returns why it could not, or
  /// `null`.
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

  /// Keeps the final score of [finished], the last state of [session], as
  /// the record if it beats it, and shows the record that is kept, or why it
  /// could not be saved (RNF-35). Nothing is shown if the screen moved on to
  /// another game meanwhile.
  ///
  /// It is shown on the last state emitted, which a [preview] may have
  /// changed while saving: its preview stays, and the events, the rejection
  /// and the failure already shown are not shown again.
  Future<void> _keepRecord(
    GameSession<C, TCell, TMove, TState> session,
    TState finished,
  ) async {
    final before = _record;
    final failure = await _saveRecord(session, finished);
    if (isClosed || !identical(_session, session)) return;
    // Not a new record if it could not be saved, or if the saved one is
    // another, such as a higher one that could not be read at the start.
    if (failure != null || _record != finished.score) _newRecord = false;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    if (failure == null && _record == before) return;
    _showAgain(screen, failure: failure);
  }

  /// Keeps the level that [won], the last state of [session], completed
  /// (RN-COM-73), and shows the best attempt kept for it (RN-HF-71) or why
  /// it could not be saved (RNF-35). Nothing is shown if the screen moved on
  /// to another game meanwhile.
  ///
  /// Either is shown on the last state emitted, as [_keepRecord] does.
  Future<void> _keepLevel(
    GameSession<C, TCell, TMove, TState> session,
    TState won,
  ) async {
    final useCases = _levelUseCases;
    if (useCases == null) return;
    final completed = useCases
        .resultOf(won, session.timer?.activeTime)
        .withPowersUsed(session.powers?.powersUsed(won) ?? 0);
    final result = await useCases.saveProgress.execute(completed);
    if (isClosed || !identical(_session, session)) return;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    switch (result) {
      case Right(value: LevelsProgress(:final levels)):
        _bestAttempt = levels[completed.levelId];
        // With the events of the winning move: a quick save can overtake
        // its frame, and without them the screen would never animate it.
        // It animates each list of events once.
        _showAgain(screen, failure: null, events: screen.events);
      case Right(value: HighScoreProgress()):
        break;
      case Left(value: final failure):
        _showAgain(screen, failure: failure);
    }
  }

  /// Shows [screen] again, with its preview, the record kept and [failure]:
  /// the events, the rejection and the failure it already showed are not
  /// shown again, unless [events] says so.
  void _showAgain(
    GameReady<C, TMove, TState> screen, {
    required AppFailure? failure,
    List<GameEvent<C>> events = const [],
  }) => emit(
    GameReady(
      screen.state,
      screen.phase,
      events: events,
      failure: failure,
      preview: screen.preview,
      record: _record,
      recordKnown: _recordKnown,
      canUndo: _canUndo,
      canRedo: _canRedo,
      undoSteps: _undoSteps,
      newRecord: _newRecord,
      bestAttempt: _bestAttempt,
    ),
  );

  /// Saves the score of [finished] as the record if it beats it, and keeps
  /// the record that is saved in [_record]; returns why it could not, or
  /// `null`.
  Future<AppFailure?> _saveRecord(
    GameSession<C, TCell, TMove, TState> session,
    TState finished,
  ) async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    final result = await useCases.saveProgress.execute(
      HighScoreResult(
        useCases.game,
        finished.score,
        powersUsed: session.powers?.powersUsed(finished) ?? 0,
      ),
    );
    switch (result) {
      case Right(value: final progress):
        // The record that is saved now is the one the device keeps.
        _record = _scoreOf(progress);
        _recordKnown = true;
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Whether the last turn can be undone now, or `null` if the game cannot
  /// undo at all (D-33).
  ///
  /// Not while the game is paused (RN-COM-24), nor while the victory waits
  /// for the player's choice: undo comes back when they keep playing, the
  /// winning move included (RN-HM-83, D-115).
  bool? get _canUndo => _history((undo) => undo.canUndo, _undoMove);

  /// Whether the last undone turn can be redone now, or `null` if the game
  /// cannot undo at all. The same pauses and victories as
  /// [_canUndo] hold it back (RN-COM-63).
  bool? get _canRedo => _history((undo) => undo.canRedo, _redoMove);

  /// What [ask] says about the history of the game, or `null` if it has no
  /// [use] case; `false` while the game is paused or at a victory that waits
  /// for the player's choice (RN-COM-24, RN-COM-63).
  bool? _history(bool Function(IUndoable undo) ask, Object? use) =>
      switch ((use, _session)) {
        (_?, GameSession(:final undo?, :final engine)) =>
          engine.phase is! VictoryPhase &&
              engine.phase is! PausedPhase &&
              ask(undo),
        _ => null,
      };

  /// How many turns can be undone in a row now: what the badge of the undo
  /// button counts (DIS-16). It is 0 when [_canUndo] is not true.
  int get _undoSteps => switch ((_canUndo, _session?.undo)) {
    (true, final undo?) => undo.undoSteps,
    _ => 0,
  };

  /// Whether a game in [phase] already ended, so its record was kept when
  /// its last move was played (RN-HL-71).
  static bool _ended(GamePhase phase) => switch (phase) {
    GameOverPhase() || VictoryPhase(canContinue: false) => true,
    _ => false,
  };

  static int? _scoreOf(VariantProgress? progress) => switch (progress) {
    HighScoreProgress(:final score) => score,
    LevelsProgress() || null => null,
  };

  @override
  Future<void> close() async {
    final pending = _pendingTurn;
    if (pending != null) await pending;
    await _session?.engine.close();
    return super.close();
  }
}
