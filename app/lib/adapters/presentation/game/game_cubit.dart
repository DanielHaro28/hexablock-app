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
/// the best attempt (D-219).
final class LevelProgressUseCases<TState> {
  /// Builds the result of a won game with [resultOf] and keeps it with
  /// [saveProgress].
  const LevelProgressUseCases({
    required this.resultOf,
    required this.saveProgress,
  });

  /// The completed level of the last state of a won game.
  final LevelCompletedResult Function(TState won) resultOf;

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
/// A variant played by levels gives its [LevelProgressUseCases]: the level
/// is kept as completed when the player wins it (RN-COM-73, D-195).
/// It shows what the use cases return and holds no rules.
final class GameCubit<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends Cubit<GameScreenState<C, TMove, TState>> {
  /// A presenter that starts the game with `options`.
  GameCubit({
    required this._startGame,
    required this._options,
    required this._applyMoveFor,
    required this._checkMoveFor,
    this._undoMoveFor,
    this._continuePlayingFor,
    this._newGameOptions,
    RecordUseCases? record,
    LevelProgressUseCases<TState>? level,
  }) : _recordUseCases = record,
       _levelUseCases = level,
       super(GameLoading<C, TMove, TState>());

  final ICommandService<StartOptions, GameSession<C, TCell, TMove, TState>>
  _startGame;
  final StartOptions _options;
  final ApplyMoveFor<C, TCell, TMove, TState> _applyMoveFor;
  final CheckMoveFor<C, TCell, TMove, TState> _checkMoveFor;
  final UndoMoveFor<C, TCell, TMove, TState>? _undoMoveFor;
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
  ICommandService<(), GamePhase>? _continuePlaying;

  /// The saved record, as the screen shows it (RN-HL-70).
  int? _record;

  /// Whether an undo is on its way, so a second tap does not undo again or
  /// show that there is nothing left to undo.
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

  /// Starts or continues the game, with its saved record if it keeps one
  /// (RN-HL-70).
  ///
  /// A record that cannot be read does not stop the game: it starts without
  /// it and shows the failure (RNF-35).
  Future<void> start() async {
    final result = await _startGame.execute(_options);
    if (isClosed) {
      if (result case Right(:final value)) await value.engine.close();
      return;
    }
    switch (result) {
      case Right(value: final session):
        await _show(session);
      case Left(value: final error):
        emit(GameNotStarted(error));
    }
  }

  /// Whether the player can ask for a new game from the screen.
  bool get offersNewGame => _newGameOptions != null;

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
    if (newGameOptions == null || _startingANewGame) return;
    _startingANewGame = true;
    try {
      final result = await _startGame.execute(newGameOptions());
      if (isClosed) {
        if (result case Right(:final value)) await value.engine.close();
        return;
      }
      switch (result) {
        case Right(value: final session):
          final old = _session;
          _leave();
          emit(GameLoading<C, TMove, TState>());
          AppFailure? failure;
          if (old != null) {
            if (!_ended(old.engine.phase)) {
              failure = await _saveRecord(old.engine.state);
            }
            await old.engine.close();
          }
          if (isClosed) {
            await session.engine.close();
            return;
          }
          await _show(session, failure: failure);
        case Left(value: final error):
          _showFailure(error);
      }
    } finally {
      _startingANewGame = false;
    }
  }

  /// Keeps playing after a victory that allows it (RN-COM-31, RN-HM-51).
  /// Does nothing before the game started, or while the first tap is on its
  /// way (a second tap).
  Future<void> continuePlaying() async {
    final session = _session;
    final continuePlaying = _continuePlaying;
    if (session == null || continuePlaying == null || _continuing) return;
    _continuing = true;
    final Either<AppFailure, GamePhase> result;
    try {
      result = await continuePlaying.execute(());
    } finally {
      _continuing = false;
    }
    if (isClosed || !identical(_session, session)) return;
    final engine = session.engine;
    emit(switch (result) {
      Right(value: final phase) => GameReady(
        engine.state,
        phase,
        record: _record,
        canUndo: _canUndo,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        canUndo: _canUndo,
      ),
    });
  }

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
    _checkMove = _checkMoveFor(session);
    // Only a game that can undo gets the use case and the button (D-33).
    _undoMove = session.undo == null ? null : _undoMoveFor?.call(session);
    _continuePlaying = _continuePlayingFor?.call(session);
    emit(
      GameReady(
        session.engine.state,
        session.engine.phase,
        failure: failure ?? readFailure,
        record: _record,
        canUndo: _canUndo,
      ),
    );
  }

  /// Lets go of the game on screen: its use cases and its previews.
  void _leave() {
    _session = null;
    _applyMove = null;
    _checkMove = null;
    _undoMove = null;
    _continuePlaying = null;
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
        canUndo: _canUndo,
      ),
      _ => GameNotStarted(failure),
    });
  }

  /// Plays [move]. Does nothing before the game started.
  ///
  /// If the move ends the game, the score is then kept as the record when it
  /// beats it (RN-HL-71), and the new record is shown. If it wins a level,
  /// the level is kept as completed (RN-COM-73); if it cannot be saved, the
  /// victory stays and the failure is shown (RNF-35). The move is shown
  /// first, without waiting for that save, so a [preview] keeps the order
  /// it relies on.
  Future<void> submit(TMove move) async {
    final session = _session;
    final applyMove = _applyMove;
    if (session == null || applyMove == null) return;
    _previewVersion++;
    final result = await applyMove.execute(move);
    if (isClosed || !identical(_session, session)) return;
    final engine = session.engine;
    emit(switch (result) {
      Right(value: AcceptedMove(:final state, :final events)) => GameReady(
        state,
        engine.phase,
        events: events,
        record: _record,
        canUndo: _canUndo,
      ),
      Right(value: RejectedMove(:final reason, :final events)) => GameReady(
        engine.state,
        engine.phase,
        events: events,
        rejection: reason,
        record: _record,
        canUndo: _canUndo,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        canUndo: _canUndo,
      ),
    });
    if (result case Right(
      value: AcceptedMove(
        :final state,
        outcome: Defeat() || Victory(canContinue: false),
      ),
    )) {
      await _keepRecord(session, state);
    }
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
  /// is on its way is ignored.
  Future<void> undo() async {
    final session = _session;
    final undoMove = _undoMove;
    if (session == null || undoMove == null || _undoing) return;
    _undoing = true;
    _previewVersion++;
    final Either<AppFailure, TState> result;
    try {
      result = await undoMove.execute(());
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
        canUndo: _canUndo,
      ),
      Left(value: final error) => GameReady(
        engine.state,
        engine.phase,
        failure: error,
        record: _record,
        canUndo: _canUndo,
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
    if (checkMove == null) return;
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
        canUndo: _canUndo,
      ),
      Left(value: final error) => GameReady(
        screen.state,
        screen.phase,
        failure: error,
        record: screen.record,
        canUndo: _canUndo,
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
        canUndo: _canUndo,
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
        return null;
      case Left(value: final error):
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
    final failure = await _saveRecord(finished);
    if (isClosed || !identical(_session, session)) return;
    final screen = state;
    if (screen is! GameReady<C, TMove, TState>) return;
    if (failure == null && _record == before) return;
    emit(
      GameReady(
        screen.state,
        screen.phase,
        failure: failure,
        preview: screen.preview,
        record: _record,
        canUndo: _canUndo,
      ),
    );
  }

  /// Keeps the level that [won], the last state of [session], completed
  /// (RN-COM-73), and shows why it could not be saved, if it could not
  /// (RNF-35). Nothing is shown if the screen moved on to another game
  /// meanwhile, or if it was saved: the level selection reads it again.
  ///
  /// The failure is shown on the last state emitted, as [_keepRecord] does.
  Future<void> _keepLevel(
    GameSession<C, TCell, TMove, TState> session,
    TState won,
  ) async {
    final useCases = _levelUseCases;
    if (useCases == null) return;
    final result = await useCases.saveProgress.execute(useCases.resultOf(won));
    if (isClosed || !identical(_session, session)) return;
    final screen = state;
    if (result case Left(value: final failure)
        when screen is GameReady<C, TMove, TState>) {
      emit(
        GameReady(
          screen.state,
          screen.phase,
          failure: failure,
          preview: screen.preview,
          record: _record,
          canUndo: _canUndo,
        ),
      );
    }
  }

  /// Saves the score of [finished] as the record if it beats it, and keeps
  /// the record that is saved in [_record]; returns why it could not, or
  /// `null`.
  Future<AppFailure?> _saveRecord(TState finished) async {
    final useCases = _recordUseCases;
    if (useCases == null) return null;
    final result = await useCases.saveProgress.execute(
      HighScoreResult(useCases.game, finished.score),
    );
    switch (result) {
      case Right(value: final progress):
        _record = _scoreOf(progress);
        return null;
      case Left(value: final error):
        return error;
    }
  }

  /// Whether the last turn can be undone now, or `null` if the game cannot
  /// undo at all (D-33).
  ///
  /// Not while the victory waits for the player's choice: undo comes back
  /// when they keep playing, the winning move included (RN-HM-83, D-115).
  bool? get _canUndo => switch ((_undoMove, _session)) {
    (_?, GameSession(:final undo?, :final engine)) =>
      engine.phase is! VictoryPhase && undo.canUndo,
    _ => null,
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
    await _session?.engine.close();
    return super.close();
  }
}
