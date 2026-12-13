import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/game/game_cubit.dart';
import 'package:hexablock_app/adapters/presentation/game/game_screen_state.dart';

typedef _Cubit = GameCubit<FakeCoord, FakeCell, FakeMove, FakeState>;
typedef _Screen = GameScreenState<FakeCoord, FakeMove, FakeState>;
typedef _Ready = GameReady<FakeCoord, FakeMove, FakeState>;

/// A step that a `given…` runs on the presenter, before the `when…`.
typedef _Step = FutureOr<void> Function(_Cubit cubit);

/// The presenter of the game screen as a test sees it (D-176,
/// ESTRATEGIA-PRUEBAS §5.1; #174, H5).
///
/// A test only says what happens: `given…` sets the game up and leaves the
/// presenter in the state the test needs, and returns this API so the calls
/// chain; a single `when…` does what the screen does (start the game, play,
/// preview or clear a move); and `then…` checks what the screen shows. This
/// class builds the presenter, its use cases, their aspects and doubles
/// (D-56), as the composition root does, so a constructor that changes is
/// fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The game is a row of cells played with [FakeRules]: a move puts a piece
/// on an empty cell, a full board ends the game, a turn scores what
/// [givenEveryTurnScores] says (nothing if no test says so), and a cell is
/// named by its index in the row.
///
/// The `when…` builds the presenter, runs what the `given…` left for it,
/// and then does its action. Almost every `then…` checks the last state
/// shown, so a test does not depend on how many states the presenter emits
/// on the way (Khorikov, p. 37). [thenOnlyThePreviewOfWasShown] and
/// [thenNoPreviewWasShown] are the exception (D-178): they check every state
/// shown since the action, because a preview that was overtaken must not
/// flash on the screen, and the last state does not show it (D-138).
final class GameCubitTestApi {
  /// The level played when [givenTheGameIsPlayedByLevels].
  static const level = 'fake-level-1';

  /// Fewer moves, then the higher score, like Hexa Sort (RN-HS-71).
  static final _bestAttempt = CriteriaProgressModel<LevelAttempt>([
    Criterion.fewer((attempt) => attempt.moves),
    Criterion.more((attempt) => attempt.score ?? 0),
  ]);

  static const _key = SavedGameKey(
    ProfileId.guest,
    GameKey('fake-game', 'fake-shape'),
  );

  late final FakeProfileRepository _profiles;
  bool? _allowedBack;

  /// The original account signs in, possibly renewing an expired session.
  GameCubitTestApi givenTheOwnerSignsIn() => _step(
    'givenTheOwnerSignsIn',
    (_) => _profiles.activate(ProfileMother.account(id: 'owner')),
  );

  /// The player closes Account and tries to return to the game.
  Future<void> whenReturningFromAccount() =>
      _when('whenReturningFromAccount', (cubit) async {
        _allowedBack = await cubit.canReturnToGame();
      });

  /// The account check allowed the player back.
  void thenCanReturn(bool allowed) => expect(_allowedBack, allowed);

  /// A different player signs in over the paused game.
  GameCubitTestApi givenAnotherPlayerSignsIn() => _step(
    'givenAnotherPlayerSignsIn',
    (_) => _profiles.activate(ProfileMother.account()),
  );

  // What the `given…` set before the presenter is built.
  int _pointsPerTurn = 0;
  int _cells = 3;
  FakePowers? _powers;
  bool _everyMoveWins = false;
  bool _canKeepPlaying = false;
  bool _keepsARecord = false;
  VariantProgress? _savedRecord;
  bool _playedByLevels = false;
  bool _levelIsUnsaved = false;
  bool _levelSavingWaits = false;
  int? _savedScore;
  int _savedPowersUsed = 0;
  bool _continueSaved = false;
  bool _startFails = false;
  bool _movesFail = false;
  bool _checksFail = false;
  bool _recordIsUnreadable = false;
  bool _recordIsUnsaved = false;
  bool _savingWaits = false;
  int? _undoLimit;
  bool _allowsRedo = false;
  bool _newGamesFail = false;
  bool _offersNewGame = true;
  bool _movesAnswerLate = false;
  _HeldMove? _heldMove;
  bool _endRescueWaits = false;
  _HeldCommand<(), EndRescueOutcome<FakeCoord, FakeState>>? _heldEndRescue;
  bool _pauseWaits = false;
  _HeldCommand<(), GameSnapshot<FakeCoord, FakeState>>? _heldPause;
  bool _checkMoveWaits = false;
  _HeldCommand<FakeMove, RejectionReason?>? _heldCheckMove;
  bool _usePowerWaits = false;
  _HeldCommand<UsePower<FakeMove>, GameTurnOutcome<FakeCoord, FakeState>>?
  _heldUsePower;
  bool _leaveWaits = false;
  _HeldCommand<(), ()>? _heldLeave;
  int _gamesStarted = 0;
  int _closeCalls = 0;
  int _leaveGameCalls = 0;
  bool _handlesCompletion = false;
  bool _writingFails = false;
  String? _level;
  bool? _left;
  bool? _restarted;
  FakeSavedGameRepository<FakeState>? _savedGames;

  // What the `given…` do on the presenter once it is built, in order.
  final _steps = <_Step>[];
  bool _somethingIsOnItsWay = false;

  final _clock = FakeClock(startDate: ProgressMother.now);
  FakeProgressRepository? _progress;
  FakeVariantFamily? _family;
  ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _activeSession;
  _Cubit? _cubit;
  _HeldSave? _heldSave;
  AssertionError? _refusal;
  final _inFlight = <Future<void>>[];
  final _shown = <_Screen>[];
  StreamSubscription<_Screen>? _watching;

  /// The game is a row of [cells] empty cells (3 if no test says otherwise).
  /// With one cell, the first move ends the game.
  GameCubitTestApi givenAGameOf(int cells) {
    _beforeTheWhen('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// A full board can still be rescued (RN-POD-20).
  GameCubitTestApi givenRescuePowers() {
    _beforeTheWhen('givenRescuePowers');
    _powers = const FakePowers();
    return this;
  }

  /// Every turn adds [points] to the score.
  GameCubitTestApi givenEveryTurnScores(int points) {
    _beforeTheWhen('givenEveryTurnScores');
    _pointsPerTurn = points;
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31, D-112).
  GameCubitTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheWhen('givenEveryMoveWins');
    _everyMoveWins = true;
    _canKeepPlaying = canKeepPlaying;
    return this;
  }

  /// The game keeps a record (D-142), and the player has none yet.
  GameCubitTestApi givenTheGameKeepsARecord() {
    _beforeTheWhen('givenTheGameKeepsARecord');
    _keepsARecord = true;
    return this;
  }

  /// The game keeps a record (D-142), and the player's is [score]
  /// (RN-HL-70).
  GameCubitTestApi givenTheRecord(int score) {
    _beforeTheWhen('givenTheRecord');
    _keepsARecord = true;
    _savedRecord = ProgressMother.record(score: score);
    return this;
  }

  /// The game is a level, [level], that is kept as completed when the
  /// player wins it (RN-COM-73, D-195); its best attempt has fewer moves
  /// and then the higher score, like Hexa Sort (RN-HS-71). Without this
  /// step the game is not played by levels, like Hexa Lines.
  GameCubitTestApi givenTheGameIsPlayedByLevels() {
    _beforeTheWhen('givenTheGameIsPlayedByLevels');
    _playedByLevels = true;
    return this;
  }

  /// The game is played by levels and the player already completed [level]
  /// in [moves] moves with [score] points.
  GameCubitTestApi givenTheLevelWasCompletedBefore({
    required int moves,
    required int score,
  }) {
    _beforeTheWhen('givenTheLevelWasCompletedBefore');
    _playedByLevels = true;
    _savedRecord = ProgressMother.levels({
      level: ProgressMother.attempt(moves: moves, score: score),
    });
    return this;
  }

  /// The game is played by levels and saving a won level waits until the
  /// test lets it go: `whenThe…BeforeTheLevelIsSaved`. It cannot go with
  /// [givenSavingTheRecordWaits].
  GameCubitTestApi givenSavingTheLevelWaits() {
    _beforeTheWhen('givenSavingTheLevelWaits');
    _playedByLevels = true;
    _levelSavingWaits = true;
    return this;
  }

  /// The game is played by levels and the device cannot save a completed
  /// one (RNF-35).
  GameCubitTestApi givenTheLevelCannotBeSaved() {
    _beforeTheWhen('givenTheLevelCannotBeSaved');
    _playedByLevels = true;
    _levelIsUnsaved = true;
    return this;
  }

  /// The player left a game unfinished with [score] points (RN-COM-33).
  GameCubitTestApi givenAGameWasSavedWith({
    required int score,
    int powersUsed = 0,
  }) {
    _beforeTheWhen('givenAGameWasSavedWith');
    _savedScore = score;
    _savedPowersUsed = powersUsed;
    return this;
  }

  /// The screen continues the saved game instead of starting a new one.
  GameCubitTestApi givenTheSavedGameContinues() {
    _beforeTheWhen('givenTheSavedGameContinues');
    _continueSaved = true;
    return this;
  }

  /// The game cannot start: the device cannot read or save it.
  GameCubitTestApi givenTheGameCannotStart() {
    _beforeTheWhen('givenTheGameCannotStart');
    _startFails = true;
    return this;
  }

  /// A move is not answered until the `when…` lets it, as a slow aspect
  /// would.
  GameCubitTestApi givenMovesAnswerLate() {
    _beforeTheWhen('givenMovesAnswerLate');
    _movesAnswerLate = true;
    return this;
  }

  /// The screen offers no new game, like a variant played by levels
  /// (D-125).
  GameCubitTestApi givenTheScreenOffersNoNewGame() {
    _beforeTheWhen('givenTheScreenOffersNoNewGame');
    _offersNewGame = false;
    return this;
  }

  /// The first game starts, but a new one asked for from the screen
  /// fails with an exception that nothing handled (RNF-35).
  GameCubitTestApi givenNewGamesCannotStart() {
    _beforeTheWhen('givenNewGamesCannotStart');
    _newGamesFail = true;
    return this;
  }

  /// Playing a move fails with an exception that nothing handled, so the
  /// game is left as it was.
  GameCubitTestApi givenPlayingAMoveFails() {
    _beforeTheWhen('givenPlayingAMoveFails');
    _movesFail = true;
    return this;
  }

  /// Checking a move fails with an error nobody expected.
  GameCubitTestApi givenCheckingAMoveFails() {
    _beforeTheWhen('givenCheckingAMoveFails');
    _checksFail = true;
    return this;
  }

  /// The device cannot read the record (RNF-35).
  GameCubitTestApi givenTheRecordCannotBeRead() {
    _beforeTheWhen('givenTheRecordCannotBeRead');
    _keepsARecord = true;
    _recordIsUnreadable = true;
    return this;
  }

  /// The device cannot save the record (RNF-35).
  GameCubitTestApi givenTheRecordCannotBeSaved() {
    _beforeTheWhen('givenTheRecordCannotBeSaved');
    _keepsARecord = true;
    _recordIsUnsaved = true;
    return this;
  }

  /// Saving the record takes until [whenTheRecordIsSaved]; if no test says
  /// so, it ends when the test does.
  GameCubitTestApi givenSavingTheRecordWaits() {
    _beforeTheWhen('givenSavingTheRecordWaits');
    _keepsARecord = true;
    _savingWaits = true;
    return this;
  }

  /// The game can undo its last turn, like Hexa Merge (RN-HM-80); without
  /// this step it cannot undo, like Hexa Lines (D-33).
  GameCubitTestApi givenTheGameCanUndoOneTurn() {
    _beforeTheWhen('givenTheGameCanUndoOneTurn');
    _undoLimit = 1;
    return this;
  }

  /// The game can undo without limit and redo, like Hexa Fit (RN-HF-80).
  GameCubitTestApi givenTheGameCanUndoAndRedo() {
    _beforeTheWhen('givenTheGameCanUndoAndRedo');
    _allowsRedo = true;
    return this;
  }

  /// The device cannot write the saved game (D-172).
  GameCubitTestApi givenTheSavedGameCannotBeWritten() {
    _beforeTheWhen('givenTheSavedGameCannotBeWritten');
    _writingFails = true;
    return this;
  }

  /// The game is played by levels and starts on [level] (D-125).
  GameCubitTestApi givenTheGameIsAtLevel(String level) {
    _beforeTheWhen('givenTheGameIsAtLevel');
    _level = level;
    return this;
  }

  /// The game is starting: its answer has not arrived yet. It must be the
  /// last `given…`.
  GameCubitTestApi givenTheGameIsStarting() =>
      _onItsWay('givenTheGameIsStarting', (cubit) => cubit.start());

  /// The player confirmed leaving and the record is still being saved (see
  /// [givenSavingTheRecordWaits]). It must be the last `given…`.
  GameCubitTestApi givenThePlayerIsLeaving() => _onItsWay(
    'givenThePlayerIsLeaving',
    (cubit) async => _left = await cubit.leave(),
  );

  /// The player resumed the paused game.
  GameCubitTestApi givenThePlayerResumed() =>
      _step('givenThePlayerResumed', (cubit) => _await(cubit.resume()));

  /// The player left the game.
  GameCubitTestApi givenThePlayerLeft() =>
      _step('givenThePlayerLeft', (cubit) => _await(cubit.leave()));

  /// The player paused the game.
  GameCubitTestApi givenThePlayerPaused() =>
      _step('givenThePlayerPaused', (cubit) => _await(cubit.pause()));

  /// The player already tried to leave once.
  GameCubitTestApi givenThePlayerTriedToLeave() =>
      _step('givenThePlayerTriedToLeave', (cubit) => _await(cubit.leave()));

  /// The player undid the last turn.
  GameCubitTestApi givenThePlayerUndid() =>
      _step('givenThePlayerUndid', (cubit) => _await(cubit.undo()));

  /// The player redid the last undone turn.
  GameCubitTestApi givenThePlayerRedid() =>
      _step('givenThePlayerRedid', (cubit) => _await(cubit.redo()));

  /// The game started and is on screen.
  GameCubitTestApi givenTheGameStarted() =>
      _step('givenTheGameStarted', (cubit) => cubit.start());

  /// The player put a piece on [cell].
  GameCubitTestApi givenThePlayerPlayed(int cell) =>
      _step('givenThePlayerPlayed', (cubit) => _await(cubit.submit(_on(cell))));

  /// The player is dragging a piece over [cell], and the screen shows its
  /// preview (D-138).
  GameCubitTestApi givenThePlayerIsPreviewing(int cell) => _step(
    'givenThePlayerIsPreviewing',
    (cubit) => _await(cubit.preview(_on(cell))),
  );

  /// The player put a piece on [cell], and the answer has not arrived yet.
  /// It must be the last `given…`.
  GameCubitTestApi givenAMoveIsOnItsWay(int cell) =>
      _onItsWay('givenAMoveIsOnItsWay', (cubit) => cubit.submit(_on(cell)));

  /// The player dragged a piece over [cell], and the answer of its preview
  /// has not arrived yet (D-138). It must be the last `given…`.
  GameCubitTestApi givenAPreviewIsOnItsWay(int cell) =>
      _onItsWay('givenAPreviewIsOnItsWay', (cubit) => cubit.preview(_on(cell)));

  /// The screen creates its presenter, which does not start the game yet.
  Future<void> whenTheScreenIsCreated() =>
      _when('whenTheScreenIsCreated', (_) {});

  /// The screen tries to create its presenter, which may refuse what it
  /// was given.
  Future<void> whenTheScreenTriesToBeCreated() async {
    _beforeTheWhen('whenTheScreenTriesToBeCreated');
    try {
      _cubit = _build();
    } on AssertionError catch (refusal) {
      _refusal = refusal;
    }
  }

  /// The game starts, or does not (ARQ-A-08).
  Future<void> whenTheGameStarts() =>
      _when('whenTheGameStarts', (cubit) => cubit.start());

  /// The app is hidden while the game is still starting.
  Future<void> whenTheAppIsHiddenWhileStarting() =>
      _when('whenTheAppIsHiddenWhileStarting', (cubit) async {
        final starting = cubit.start();
        await cubit.pause();
        await starting;
      });

  /// The screen closes while the game is still starting.
  Future<void> whenTheScreenClosesWhileStarting() =>
      _when('whenTheScreenClosesWhileStarting', (cubit) async {
        final starting = cubit.start();
        await cubit.close();
        await starting;
      });

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) =>
      _when('whenThePlayerPlays', (cubit) => cubit.submit(_on(cell)));

  GameCubitTestApi givenThePlayerUsedTheRescuePower(int cell) => _step(
    'givenThePlayerUsedTheRescuePower',
    (cubit) => _await(cubit.usePower(FakePower.clear.spec.id, _on(cell).cell)),
  );

  Future<void> whenThePlayerUsesTheRescuePower(int cell) => _when(
    'whenThePlayerUsesTheRescuePower',
    (cubit) => cubit.usePower(FakePower.clear.spec.id, _on(cell).cell),
  );

  Future<void> whenThePlayerEndsRescue() =>
      _when('whenThePlayerEndsRescue', (cubit) => cubit.endRescue());

  Future<void> whenThePlayerPausesWhileMoveIsOnItsWay() =>
      _when('whenThePlayerPausesWhileMoveIsOnItsWay', (cubit) async {
        await cubit.pause();
        _heldMove?.release();
      });

  GameCubitTestApi givenEndRescueWaits() {
    _beforeTheWhen('givenEndRescueWaits');
    _endRescueWaits = true;
    return this;
  }

  /// Marks the presenter as handling completion at turn end (D-216).
  GameCubitTestApi givenHandlesCompletion() {
    _beforeTheWhen('givenHandlesCompletion');
    _handlesCompletion = true;
    return this;
  }

  GameCubitTestApi givenPauseWaits() {
    _beforeTheWhen('givenPauseWaits');
    _pauseWaits = true;
    return this;
  }

  /// Checking a drag preview waits until the test releases it.
  GameCubitTestApi givenCheckingAMoveWaits() {
    _beforeTheWhen('givenCheckingAMoveWaits');
    _checkMoveWaits = true;
    return this;
  }

  /// Using a power waits until the test releases it.
  GameCubitTestApi givenUsingAPowerWaits() {
    _beforeTheWhen('givenUsingAPowerWaits');
    _usePowerWaits = true;
    return this;
  }

  /// Leaving the game waits until the test releases it.
  GameCubitTestApi givenLeavingWaits() {
    _beforeTheWhen('givenLeavingWaits');
    _leaveWaits = true;
    return this;
  }

  Future<void> whenThePlayerEndsRescueAndLeaves() =>
      _when('whenThePlayerEndsRescueAndLeaves', (cubit) async {
        await cubit.endRescue();
        _left = await cubit.leave();
      });

  Future<void> whenThePlayerEndsRescueAndLeavesWhilePending() =>
      _when('whenThePlayerEndsRescueAndLeavesWhilePending', (cubit) async {
        final rescueFuture = cubit.endRescue();
        final blockedLeave = await cubit.leave();
        expect(blockedLeave, isFalse);
        _heldEndRescue?.release();
        await rescueFuture;
        _left = await cubit.leave();
        await cubit.close();
      });

  Future<void> whenThePlayerPausesThenResumes() =>
      _when('whenThePlayerPausesThenResumes', (cubit) async {
        await cubit.pause();
        expect(_ready.phase, isA<PausedPhase>());
        expect(_ready.canPause, isFalse);
        await cubit.resume();
      });

  Future<void> whenThePlayerPausesAndResumesWhileSaving() =>
      _when('whenThePlayerPausesAndResumesWhileSaving', (cubit) async {
        final pauseFuture = cubit.pause();
        final resumeFuture = cubit.resume();
        _heldPause?.release();
        await pauseFuture;
        await resumeFuture;
      });

  /// Starts using the rescue power on [cell], asks to pause while it is in
  /// flight, and then lets the power finish.
  Future<void> whenThePlayerPausesWhileUsingTheRescuePower(int cell) =>
      _when('whenThePlayerPausesWhileUsingTheRescuePower', (cubit) async {
        final powerFuture = cubit.usePower(
          FakePower.clear.spec.id,
          _on(cell).cell,
        );
        await cubit.pause();
        expect(_ready.phase, isNot(isA<PausedPhase>()));
        _heldUsePower?.release();
        await powerFuture;
      });

  /// Starts leaving the game, closes the screen while pause is in flight, and
  /// then lets pause finish.
  Future<void> whenTheScreenClosesWhilePauseIsInFlightOnLeave() =>
      _when('whenTheScreenClosesWhilePauseIsInFlightOnLeave', (cubit) async {
        final leaveFuture = cubit.leave();
        await cubit.close();
        _heldPause?.release();
        _left = await leaveFuture;
      });

  /// Starts leaving the game, tries to restart while leaving is in flight,
  /// and then lets leaving finish.
  Future<void> whenThePlayerRestartsWhileLeavingIsInFlight() =>
      _when('whenThePlayerRestartsWhileLeavingIsInFlight', (cubit) async {
        final leaveFuture = cubit.leave();
        _restarted = await cubit.restart();
        _heldLeave?.release();
        _left = await leaveFuture;
      });

  void thenEachReplacedSessionWasClosedOnce() {
    final sessions = _family?.createdSessions ?? const [];
    expect(sessions, isNotEmpty);
    final current = _activeSession?.currentSession;
    for (final session in sessions) {
      if (!identical(session, current)) {
        expect(session.engine.isClosed, isTrue);
      }
    }
  }

  void thenCloseWasCalledOnce() {
    expect(_closeCalls, 1);
  }

  /// Asserts that `leaveGame` was never invoked.
  void thenLeaveGameWasNotCalled() {
    expect(_leaveGameCalls, 0);
  }

  void thenTheScreenCanStillPause(bool expected) {
    expect(_ready.canPause, expected);
  }

  void thenEventsWereEmittedAtMostOnce() {
    final withEvents = _shown.whereType<_Ready>().where(
      (screen) => screen.events.isNotEmpty,
    );
    expect(withEvents.length, lessThanOrEqualTo(1));
  }

  /// No emission recorded since the `when…` carried turn events.
  void thenNoEventsWereEmittedDuringWhen() {
    final withEvents = _shown.whereType<_Ready>().where(
      (screen) => screen.events.isNotEmpty,
    );
    expect(withEvents, isEmpty);
  }

  /// At least one emission recorded since the `when…` carried turn events.
  void thenEventsWereEmitted() {
    final withEvents = _shown.whereType<_Ready>().where(
      (screen) => screen.events.isNotEmpty,
    );
    expect(withEvents, isNotEmpty);
  }

  void thenTheRescuePowerWasAppliedTo(int cell) {
    expect(_ready.state.board.cell(_on(cell).cell), isNull);
    expect(_ready.state.powersUsed, 1);
  }

  void thenCannotPayFailureIsShown() {
    expect(_ready.failure, const RuleFailure(UsePowerUseCase.cannotPay));
  }

  /// The player drags a piece over [cell], without letting it go (D-138).
  Future<void> whenThePlayerPreviews(int cell) =>
      _when('whenThePlayerPreviews', (cubit) => cubit.preview(_on(cell)));

  /// Starts previewing [previewCell], plays [playCell] before the check
  /// answers, and then lets the check answer.
  Future<void> whenThePlayerPreviewsAndPlaysBeforeItAnswers(
    int previewCell,
    int playCell,
  ) => _when('whenThePlayerPreviewsAndPlaysBeforeItAnswers', (cubit) async {
    final previewFuture = cubit.preview(_on(previewCell));
    await cubit.submit(_on(playCell));
    _heldCheckMove?.release();
    await previewFuture;
  });

  /// Starts previewing [cell], clears the preview before the check answers,
  /// and then lets the check answer.
  Future<void> whenThePlayerPreviewsAndClearsBeforeItAnswers(int cell) =>
      _when('whenThePlayerPreviewsAndClearsBeforeItAnswers', (cubit) async {
        final previewFuture = cubit.preview(_on(cell));
        cubit.clearPreview();
        _heldCheckMove?.release();
        await previewFuture;
      });

  /// Starts previewing [firstCell], starts previewing [secondCell] before the
  /// first check answers, and then lets the checks answer.
  Future<void> whenThePlayerPreviewsAnotherCellBeforeTheFirstAnswers(
    int firstCell,
    int secondCell,
  ) => _when('whenThePlayerPreviewsAnotherCellBeforeTheFirstAnswers', (
    cubit,
  ) async {
    final first = cubit.preview(_on(firstCell));
    final second = cubit.preview(_on(secondCell));
    _heldCheckMove?.release();
    await Future.wait([first, second]);
  });

  /// The player keeps playing after the victory (RN-COM-31).
  Future<void> whenThePlayerKeepsPlaying() =>
      _when('whenThePlayerKeepsPlaying', (cubit) => cubit.continuePlaying());

  /// The player taps "keep playing" twice, before the first tap is
  /// answered.
  Future<void> whenThePlayerKeepsPlayingTwiceInARow() => _when(
    'whenThePlayerKeepsPlayingTwiceInARow',
    (cubit) => Future.wait([cubit.continuePlaying(), cubit.continuePlaying()]),
  );

  /// The player ends this game and starts a new one (RN-HM-51).
  Future<void> whenThePlayerStartsANewGame() =>
      _when('whenThePlayerStartsANewGame', (cubit) => cubit.newGame());

  /// The player starts a new game, and only then the move on its way
  /// answers (see [givenMovesAnswerLate]).
  Future<void> whenThePlayerStartsANewGameBeforeTheMoveAnswers() =>
      _when('whenThePlayerStartsANewGameBeforeTheMoveAnswers', (cubit) async {
        await cubit.newGame();
        (_heldMove ?? fail('Use givenMovesAnswerLate')).release();
      });

  /// The player taps "new game" twice before the first one answers.
  Future<void> whenThePlayerAsksForTwoNewGamesAtOnce() =>
      _when('whenThePlayerAsksForTwoNewGamesAtOnce', (cubit) async {
        await Future.wait([cubit.newGame(), cubit.newGame()]);
      });

  /// The player undoes the last turn (RN-COM-60).
  Future<void> whenThePlayerUndoes() =>
      _when('whenThePlayerUndoes', (cubit) => cubit.undo());

  /// The player redoes the last undone turn (RN-HF-80).
  Future<void> whenThePlayerRedoes() =>
      _when('whenThePlayerRedoes', (cubit) => cubit.redo());

  /// The player taps undo twice, before the first tap is answered.
  Future<void> whenThePlayerUndoesTwiceInARow() => _when(
    'whenThePlayerUndoesTwiceInARow',
    (cubit) => Future.wait([cubit.undo(), cubit.undo()]),
  );

  /// The player lets go of the piece off the board, or takes it away.
  Future<void> whenThePreviewIsCleared() =>
      _when('whenThePreviewIsCleared', (cubit) => cubit.clearPreview());

  /// The record that [givenSavingTheRecordWaits] held is saved.
  Future<void> whenTheRecordIsSaved() => _when('whenTheRecordIsSaved', (_) {
    final save =
        _heldSave ?? fail('No save is waiting: use givenSavingTheRecordWaits');
    save.release();
  });

  /// The level progress that [givenSavingTheLevelWaits] held is saved.
  Future<void> whenTheLevelIsSaved() => _when('whenTheLevelIsSaved', (_) {
    final save =
        _heldSave ?? fail('No save is waiting: use givenSavingTheLevelWaits');
    save.release();
  });

  /// The player pauses, or the app goes to the background (NAV-04).
  Future<void> whenThePlayerPauses() =>
      _when('whenThePlayerPauses', (cubit) => cubit.pause());

  /// The player resumes the paused game.
  Future<void> whenThePlayerResumes() =>
      _when('whenThePlayerResumes', (cubit) => cubit.resume());

  /// The player restarts the game from the pause (NAV-04).
  Future<void> whenThePlayerRestarts() => _when(
    'whenThePlayerRestarts',
    (cubit) async => _restarted = await cubit.restart(),
  );

  /// The player confirms leaving the game (D-216).
  Future<void> whenThePlayerLeaves() => _when(
    'whenThePlayerLeaves',
    (cubit) async => _left = await cubit.leave(),
  );

  /// The player taps "keep playing" and only then the record is saved.
  Future<void> whenThePlayerResumesBeforeTheRecordIsSaved() =>
      _when('whenThePlayerResumesBeforeTheRecordIsSaved', (cubit) async {
        await cubit.resume();
        (_heldSave ?? fail('Use givenSavingTheRecordWaits')).release();
      });

  /// The player restarts and only then the record is saved.
  Future<void> whenThePlayerRestartsBeforeTheRecordIsSaved() =>
      _when('whenThePlayerRestartsBeforeTheRecordIsSaved', (cubit) async {
        await cubit.restart();
        (_heldSave ?? fail('Use givenSavingTheRecordWaits')).release();
      });

  /// The player starts a new game and only then the won level is saved
  /// ([givenSavingTheLevelWaits]).
  Future<void> whenThePlayerStartsANewGameBeforeTheLevelIsSaved() =>
      _when('whenThePlayerStartsANewGameBeforeTheLevelIsSaved', (cubit) async {
        await cubit.newGame();
        (_heldSave ?? fail('Use givenSavingTheLevelWaits')).release();
      });

  /// A new game starts, the held save from the previous game completes, and
  /// the new game is paused and resumed (T-38 regression).
  Future<void> whenANewGameOpensAndPreviousSaveCompletesBeforePauseResume() =>
      _when('whenANewGameOpensAndPreviousSaveCompletesBeforePauseResume', (
        cubit,
      ) async {
        await cubit.newGame();
        (_heldSave ??
                fail(
                  'Use givenSavingTheLevelWaits or givenSavingTheRecordWaits',
                ))
            .release();
        await Future<void>.delayed(Duration.zero);
        await cubit.pause();
        await cubit.resume();
      });

  /// The screen closes and only then the won level is saved
  /// ([givenSavingTheLevelWaits]).
  Future<void> whenTheScreenClosesBeforeTheLevelIsSaved() =>
      _when('whenTheScreenClosesBeforeTheLevelIsSaved', (cubit) async {
        await cubit.close();
        (_heldSave ?? fail('Use givenSavingTheLevelWaits')).release();
      });

  /// The app goes to the background while the game is being restarted.
  Future<void> whenTheAppIsHiddenWhileRestarting() => _when(
    'whenTheAppIsHiddenWhileRestarting',
    (cubit) => Future.wait([cubit.restart(), cubit.pause()]),
  );

  /// The player asks to leave while the game is being restarted.
  Future<void> whenThePlayerLeavesWhileRestarting() =>
      _when('whenThePlayerLeavesWhileRestarting', (cubit) async {
        final restarting = cubit.restart();
        _left = await cubit.leave();
        await restarting;
      });

  /// The player can choose a rescue power (RN-POD-20).
  void thenTheGameOffersRescue() {
    expect(_ready.phase, const RescuePhase());
  }

  /// The game paused in rescue, preserving the offer (RN-POD-22).
  void thenRescueIsPaused() {
    expect(_ready.phase, const PausedPhase(inRescue: true));
  }

  /// The game is paused (RN-COM-31).
  void thenTheGameIsPaused() {
    expect(_ready.phase, const PausedPhase());
  }

  /// The screen may go back to the menu.
  void thenTheScreenCanBeLeft() {
    expect(_left, isTrue);
  }

  /// The screen stays on the game.
  void thenTheScreenStays() {
    expect(_left, isFalse);
  }

  /// The board is the one of [level] (D-125).
  void thenTheGameIsAtLevel(String level) {
    expect(
      _ready.state,
      isA<FakeLevelState>().having((s) => s.levelId, 'levelId', level),
    );
  }

  /// There is no saved game left to continue (RN-COM-35).
  void thenThereIsNoSavedGame() {
    expect(_savedGames?.savedAt(_key), isNull);
  }

  /// The saved game is the one on screen (RN-COM-33).
  void thenTheGameIsSaved() {
    expect(_savedGames?.savedAt(_key)?.state, _ready.state);
  }

  /// Only one new game was started after the first one.
  void thenOnlyOneNewGameWasStarted() {
    expect(_gamesStarted, 2);
  }

  /// The first game is still the only one started.
  void thenTheGameWasNotReplaced() {
    expect(_gamesStarted, 1);
  }

  /// No game was started after the first one, and the screen offers none.
  void thenNoNewGameWasStarted() {
    expect(_gamesStarted, 1);
    expect(_cubit?.offersNewGame, isFalse);
  }

  /// The screen shows the undo button, enabled (RN-COM-60).
  void thenUndoIsAvailable() {
    expect(_ready.canUndo, isTrue);
  }

  /// The screen shows the undo button, disabled (RN-HM-81).
  void thenUndoIsDisabled() {
    expect(_ready.canUndo, isFalse);
  }

  /// The screen shows the redo button, enabled (RN-HF-80).
  void thenRedoIsAvailable() {
    expect(_ready.canRedo, isTrue);
  }

  /// The screen shows the redo button, disabled (RN-HF-82).
  void thenRedoIsDisabled() {
    expect(_ready.canRedo, isFalse);
  }

  /// The badge of the undo button counts [steps] (DIS-16).
  void thenTheUndoStepsAre(int steps) {
    expect(_ready.undoSteps, steps);
  }

  /// The screen shows no undo button: the game cannot undo (D-33).
  void thenThereIsNoUndoButton() {
    expect(_ready.canUndo, isNull);
  }

  /// The game is still loading: it has not started.
  void thenTheGameIsLoading() {
    expect(_screen, const GameLoading<FakeCoord, FakeMove, FakeState>());
  }

  /// The game did not start, and the screen shows [failure].
  void thenTheGameDidNotStart(AppFailure failure) {
    expect(_screen, GameNotStarted<FakeCoord, FakeMove, FakeState>(failure));
  }

  /// The screen shows a new game and nothing else: an empty board being
  /// played, with no events, preview, failure or record.
  void thenTheNewGameIsShown() {
    thenAFreshGameIsPlayed();
    expect(_ready.canPause, isTrue);
    expect(_ready.events, isEmpty);
    expect(_ready.preview, isNull);
    expect(_ready.failure, isNull);
    expect(_ready.rejection, isNull);
    expect(_ready.record, isNull);
    expect(_ready.bestAttempt, isNull);
    expect(_ready.newRecord, isFalse);
  }

  /// The game on screen is a fresh one, not the saved one: it is being
  /// played, from an empty board and no points.
  void thenAFreshGameIsPlayed() {
    expect(_ready.state, FakeState(_emptyBoard));
    expect(_ready.phase, const PlayingPhase());
  }

  /// A fresh game is on screen, paused.
  void thenAFreshGameIsPaused() {
    expect(_ready.state, FakeState(_emptyBoard));
    expect(_ready.phase, const PausedPhase());
  }

  /// The saved game is still the one with [score] points.
  void thenTheSavedGameStillHas(int score) {
    expect(_savedGames?.savedAt(_key)?.state.score, score);
  }

  /// The board shows a piece on [cell].
  void thenTheCellIsTaken(int cell) {
    expect(_ready.state.board.cell(_at(cell)), const FakeCell('x'));
  }

  /// The board shows no piece.
  void thenNoCellIsTaken() {
    expect(_ready.state.board, _emptyBoard);
  }

  /// The board has a piece on every cell.
  void thenTheBoardIsFull() {
    expect(_ready.state.board.emptyCells, isEmpty);
  }

  /// The game goes on (RN-COM-31).
  void thenTheGameGoesOn() {
    expect(_ready.phase, const PlayingPhase());
  }

  /// The player won the game, and it does not go on (RN-COM-31).
  void thenTheGameIsWon() {
    expect(_ready.phase, const VictoryPhase(canContinue: false));
  }

  /// The game is over (RN-COM-31).
  void thenTheGameIsOver() {
    expect(_ready.phase, const GameOverPhase());
  }

  /// The score marker reads [score].
  void thenTheScoreIs(int score) {
    expect(_ready.state.score, score);
  }

  /// The screen shows the events of the move, for its animations (D-32).
  void thenTheEventsOfTheMoveAreShown() {
    expect(_ready.events, contains(const FakeEvent('apply')));
  }

  /// The screen shows no event, so it replays no animation.
  void thenNoEventIsShown() {
    expect(_ready.events, isEmpty);
  }

  /// The screen shows that the move was rejected because [cell] is taken
  /// (D-95).
  void thenTheMoveIsRejectedBecauseTheCellIsTaken(int cell) {
    expect(_ready.rejection, CellOccupied(_at(cell)));
  }

  /// The screen shows no rejection.
  void thenNoRejectionIsShown() {
    expect(_ready.rejection, isNull);
  }

  /// The screen shows no failure.
  void thenNoFailureIsShown() {
    expect(_ready.failure, isNull);
  }

  /// The screen shows [failure] (RNF-35).
  void thenTheFailureShownIs(AppFailure failure) {
    expect(_ready.failure, failure);
  }

  /// The screen previews a move on [cell] that would be played (D-138).
  void thenThePreviewFits(int cell) {
    final preview = _ready.preview;
    expect(preview, MovePreview(_on(cell)));
    expect(preview?.isValid, isTrue);
  }

  /// The screen previews a move on [cell] that would be rejected because
  /// the cell is taken (D-138).
  void thenThePreviewDoesNotFitBecauseTheCellIsTaken(int cell) {
    final preview = _ready.preview;
    expect(preview, MovePreview(_on(cell), rejection: CellOccupied(_at(cell))));
    expect(preview?.isValid, isFalse);
  }

  /// The screen previews a move on [cell], whether it fits or not.
  void thenThePreviewIsOf(int cell) {
    expect(_ready.preview?.move, _on(cell));
  }

  /// The screen previews no move.
  void thenThereIsNoPreview() {
    expect(_ready.preview, isNull);
  }

  /// The screen shows a record of [score] (RN-HL-70).
  void thenTheRecordShownIs(int score) {
    expect(_ready.record, score);
  }

  /// The screen says that this game set a new record (PRG-02, D-239).
  void thenItIsANewRecord() {
    expect(_ready.newRecord, isTrue);
  }

  /// The screen does not say that this game set a new record.
  void thenItIsNoNewRecord() {
    expect(_ready.newRecord, isFalse);
  }

  /// The screen shows [moves] and [score] as the best attempt on the level.
  void thenTheBestAttemptIs({required int moves, required int score}) {
    expect(
      _ready.bestAttempt,
      isA<LevelAttempt>()
          .having((attempt) => attempt.moves, 'moves', moves)
          .having((attempt) => attempt.score, 'score', score),
    );
  }

  /// The screen shows no best attempt (e.g. a new session was not polluted).
  void thenThereIsNoBestAttempt() {
    expect(_ready.bestAttempt, isNull);
  }

  /// The screen shows no record.
  void thenNoRecordIsShown() {
    expect(_ready.record, isNull);
  }

  /// The screen says that the record could not be read, so it shows none
  /// and promises no new one (D-258).
  void thenTheRecordIsUnknown() {
    expect(_ready.recordKnown, isFalse);
  }

  /// The screen knows the saved record again.
  void thenTheRecordIsKnown() {
    expect(_ready.recordKnown, isTrue);
  }

  /// The restart answered that the new game could not start (D-259).
  void thenTheRestartFailed() {
    expect(_restarted, isFalse);
  }

  /// The device keeps a record of [score], achieved now (RN-HL-71).
  void thenTheSavedRecordIs(int score) {
    expect(
      _savedProgress,
      ProgressMother.record(score: score, at: _clock.now()),
    );
  }

  /// The device keeps the new record alongside a distinct ranked record.
  void thenTheSavedRecordsAre({required int overall, required int ranked}) {
    expect(
      _savedProgress,
      isA<HighScoreProgress>()
          .having((record) => record.score, 'overall score', overall)
          .having((record) => record.ranked?.score, 'ranked score', ranked),
    );
  }

  /// The device keeps [level] completed without a ranked attempt.
  void thenTheCompletedLevelIsUnranked() {
    expect(
      _savedProgress,
      isA<LevelsProgress>()
          .having(
            (progress) => progress.levels.containsKey(level),
            'completed',
            isTrue,
          )
          .having(
            (progress) => progress.ranked.containsKey(level),
            'ranked',
            isFalse,
          ),
    );
  }

  /// The device keeps the record of [score] that it had before.
  void thenTheSavedRecordIsStill(int score) {
    expect(_savedProgress, ProgressMother.record(score: score));
  }

  /// The presenter was not created: what it was given does not go
  /// together.
  void thenTheScreenRefusesIt() {
    expect(_refusal, isNotNull);
    expect(_cubit, isNull);
  }

  /// The device keeps no record.
  void thenNoRecordIsSaved() {
    expect(_savedProgress, isNull);
  }

  /// The device keeps [level] as completed, with an attempt of [moves]
  /// moves and [score] points achieved now (RN-COM-73, RN-HS-70).
  void thenTheLevelIsSavedAsCompleted({
    required int moves,
    required int score,
  }) {
    expect(
      _savedProgress,
      ProgressMother.levels({
        level: ProgressMother.attempt(
          moves: moves,
          score: score,
          at: _clock.now(),
        ),
      }),
    );
  }

  /// The device keeps the attempt of [level] that it had before: [moves]
  /// moves and [score] points (RN-COM-83).
  void thenTheLevelIsStillCompletedWith({
    required int moves,
    required int score,
  }) {
    expect(
      _savedProgress,
      ProgressMother.levels({
        level: ProgressMother.attempt(moves: moves, score: score),
      }),
    );
  }

  /// Since the `when…`, the screen showed no failure.
  void thenNoFailureWasEverShown() {
    expect([for (final screen in _shown) ?_failureOf(screen)], isEmpty);
  }

  static AppFailure? _failureOf(_Screen screen) => switch (screen) {
    _Ready(:final failure) => failure,
    _ => null,
  };

  /// The device keeps no completed level.
  void thenNoLevelIsSaved() {
    expect(_savedProgress, isNot(isA<LevelsProgress>()));
  }

  /// Since the `when…`, the screen previewed only the move on [cell]: the
  /// answer of a preview that was overtaken never flashed on it (D-138,
  /// D-178).
  void thenOnlyThePreviewOfWasShown(int cell) {
    final previews = [
      for (final screen in _shown)
        if (screen case _Ready(:final preview?)) preview.move,
    ];
    expect(previews, isNotEmpty);
    expect(previews, everyElement(_on(cell)));
  }

  /// Since the `when…`, the screen previewed no move: the answer of a
  /// preview that a move overtook never flashed on it (D-138, D-178).
  void thenNoPreviewWasShown() {
    final previews = [
      for (final screen in _shown)
        if (screen case _Ready(:final preview?)) preview,
    ];
    expect(previews, isEmpty);
  }

  /// Builds the presenter, runs the steps of the `given…`, then [action],
  /// and waits until the screen has nothing left to show.
  Future<void> _when(
    String name,
    FutureOr<void> Function(_Cubit) action,
  ) async {
    if (_cubit != null || _refusal != null) {
      throw StateError('$name: a test has a single when… (Khorikov, p. 43-44)');
    }
    final cubit = _cubit = _build();
    for (final step in _steps) {
      final done = step(cubit);
      if (done is Future<void>) await done;
    }
    // No `await` between the last step and the action: an answer that a
    // `given…` left on its way must arrive after this, so the states it
    // shows are recorded and the emitted `then…` can see them (D-178).
    _watching = cubit.stream.listen(_shown.add);
    final done = action(cubit);
    if (done is Future<void>) _inFlight.add(done);
    await _settle();
  }

  /// The presenter, wired as the composition root does (ARQ-03 §4).
  _Cubit _build() {
    final savedGames = _savedGames = FakeSavedGameRepository<FakeState>();
    if (_savedScore case final score?) {
      savedGames.scheduleSave(
        _key,
        SavedGame(
          FakeState(_emptyBoard, score: score, powersUsed: _savedPowersUsed),
        ),
      );
    }
    if (_writingFails) savedGames.failFlushes();
    final family = FakeVariantFamily(
      width: _cells,
      levels: switch (_level) {
        final level? => {level: _cells},
        null => null,
      },
      undoLimit: _undoLimit,
      allowsRedo: _allowsRedo,
      rules: () => FakeRules(
        powers: _powers,
        pointsPerTurn: _pointsPerTurn,
        victoryWhen: _everyMoveWins ? (_) => true : null,
        canContinue: _canKeepPlaying,
      ),
    );
    final progress = _progress = FakeProgressRepository({
      if (_savedRecord case final record?) (ProfileId.guest, _key.game): record,
    });
    final profiles = _profiles = FakeProfileRepository(
      guestCreatedAt: ProfileMother.createdAt,
    );
    final rescuePower = FakePower.clear.spec.id;
    final spends = FakeSpendLedgerRepository({
      if (_powers != null)
        _key.profile: [SpendEntryMother.purchase(rescuePower, jars: 0)],
    });
    // Only the balance of the owner matters to a game (#370).
    final wallet = FakeWalletReader(spends, ShopCatalog([]));
    final activeSession = _activeSession =
        ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>();
    _family = family;
    final owner = GameOwner(profiles, _key.game);
    ICommandService<GameResult, VariantProgress> saveProgress = _recordIsUnsaved
        ? _Throwing(const PersistenceException())
        : SaveProgressUseCase(progress, owner, _clock, FakeUnitOfWork());
    if (_savingWaits) saveProgress = _heldSave = _HeldSave(saveProgress);
    ICommandService<FakeMove, GameTurnOutcome<FakeCoord, FakeState>> move =
        _movesFail
        ? _Throwing(const PersistenceException())
        : ApplyMoveUseCase(activeSession, savedGames, owner, wallet: wallet);
    if (_movesAnswerLate && _heldMove == null) {
      move = _heldMove = _HeldMove(move);
    }
    ICommandService<(), GameSnapshot<FakeCoord, FakeState>> pauseGame =
        PauseGameUseCase(activeSession, savedGames, owner);
    if (_pauseWaits && _heldPause == null) {
      pauseGame = _heldPause = _HeldCommand(pauseGame);
    }
    ICommandService<(), EndRescueOutcome<FakeCoord, FakeState>> endRescue =
        EndRescueUseCase(activeSession, savedGames, owner);
    if (_endRescueWaits && _heldEndRescue == null) {
      endRescue = _heldEndRescue = _HeldCommand(endRescue);
    }
    ICommandService<FakeMove, RejectionReason?> checkMove = _checksFail
        ? _Throwing(StateError('broken'))
        : CheckMoveUseCase(activeSession);
    if (_checkMoveWaits && _heldCheckMove == null) {
      checkMove = _heldCheckMove = _HeldCommand(checkMove);
    }
    ICommandService<UsePower<FakeMove>, GameTurnOutcome<FakeCoord, FakeState>>
    usePower = UsePowerUseCase(
      activeSession,
      savedGames,
      owner,
      wallet,
      spends,
      FakeUnitOfWork(),
      _clock,
      () => 'rescue-spend',
    );
    if (_usePowerWaits && _heldUsePower == null) {
      usePower = _heldUsePower = _HeldCommand(usePower);
    }
    ICommandService<(), ()> leaveGame = LeaveGameUseCase(
      activeSession,
      savedGames,
      owner,
    );
    if (_leaveWaits && _heldLeave == null) {
      leaveGame = _heldLeave = _HeldCommand(leaveGame);
    }
    final cubit = GameCubit<FakeCoord, FakeCell, FakeMove, FakeState>(
      checkOwner: CheckGameOwnerUseCase(owner),
      handlesCompletion: _handlesCompletion,
      startGame: _guarded(
        _Counted(
          _startFails
              ? _Throwing(const PersistenceException())
              : StartGameUseCase(family, savedGames, owner, activeSession),
          // Reading the saved game before a new one (D-221) is not one.
          onCall: (command) {
            if (command is StartNew) _gamesStarted++;
          },
          failAfterFirst: _newGamesFail,
        ),
      ),
      options: _continueSaved
          ? const ContinueSaved()
          : StartNew(NewGameOptions(seed: 1, levelId: _level)),
      applyMove: _guarded(move),
      checkMove: _guarded<FakeMove, RejectionReason?>(checkMove),
      usePower: _guarded(usePower),
      powerMoveOf: (id, target) => id == rescuePower && target is FakeCoord
          ? FakeMove.usePower(FakePower.clear, target)
          : null,
      undoMove: _guarded(UndoMoveUseCase(activeSession, savedGames, owner)),
      redoMove: _guarded(RedoMoveUseCase(activeSession, savedGames, owner)),
      continuePlaying: _guarded(
        ContinuePlayingUseCase(activeSession, savedGames, owner),
      ),
      pauseGame: _guarded(pauseGame),
      resumeGame: _guarded(ResumeGameUseCase(activeSession)),
      leaveGame: _guarded(
        _Counted(leaveGame, onCall: (_) => _leaveGameCalls++),
      ),
      endRescue: _guarded(endRescue),
      closeGame: _Counted(
        CloseGameUseCase(activeSession),
        onCall: (_) => _closeCalls++,
      ),
      readActiveTime: () => activeSession.activeTime,
      restartOptions: (levelId) =>
          StartNew(NewGameOptions(seed: 2, levelId: levelId)),
      newGameOptions: _offersNewGame
          ? () => StartNew(NewGameOptions(seed: 2))
          : null,
      record: _keepsARecord
          ? RecordUseCases(
              game: _key.game,
              getProgress: _guarded(
                _recordIsUnreadable
                    ? _Throwing(const PersistenceException())
                    : GetProgressUseCase(progress, profiles, owner: owner),
              ),
              saveProgress: _guarded(saveProgress),
            )
          : null,
      level: _playedByLevels
          ? LevelProgressUseCases(
              resultOf: (won, _) => LevelCompletedResult(
                _key.game,
                levelId: level,
                // The fake game places one piece per move, so the pieces
                // on the board are the moves made.
                moves: won.board.contents.length,
                score: won.score,
                model: _bestAttempt,
              ),
              saveProgress: _guarded(_levelSave(progress, owner)),
            )
          : null,
    );
    addTearDown(() async {
      _heldSave?.release();
      _heldCheckMove?.release();
      _heldUsePower?.release();
      _heldLeave?.release();
      _heldPause?.release();
      _heldEndRescue?.release();
      await Future.wait(_inFlight);
      await _watching?.cancel();
      await cubit.close();
    });
    return cubit;
  }

  /// What saves a won level: it fails with [givenTheLevelCannotBeSaved],
  /// and waits with [givenSavingTheLevelWaits].
  ICommandService<GameResult, VariantProgress> _levelSave(
    FakeProgressRepository progress,
    GameOwner owner,
  ) {
    final ICommandService<GameResult, VariantProgress> save = _levelIsUnsaved
        ? _Throwing(const PersistenceException())
        : SaveProgressUseCase(progress, owner, _clock, FakeUnitOfWork());
    if (!_levelSavingWaits) return save;
    if (_heldSave != null) {
      throw StateError('Only one save waits: the record or the level');
    }
    return _heldSave = _HeldSave(save);
  }

  /// [service] wrapped by the aspect that turns an exception into a
  /// failure, as every use case of the screen is (RNF-35).
  static ICommandService<TCommand, TResult> _guarded<TCommand, TResult>(
    ICommandService<TCommand, TResult> service,
  ) => ExceptionAspect(service, FakeLogger(), name: 'game-cubit-test');

  /// Waits for [action] and everything still on its way.
  Future<void> _await(Future<void> action) {
    _inFlight.add(action);
    return _settle();
  }

  /// Waits until the screen has nothing left to show. A save that
  /// [givenSavingTheRecordWaits] holds cannot end, so then it only lets
  /// everything else run.
  Future<void> _settle() async {
    if (!(_heldSave?.isHeld ?? false)) {
      final pending = [..._inFlight];
      _inFlight.clear();
      await Future.wait(pending);
    }
    await pumpEventQueue();
  }

  GameCubitTestApi _step(String name, _Step step) {
    _beforeTheWhen(name);
    if (_somethingIsOnItsWay) {
      throw StateError('$name: it goes before the answer that is on its way');
    }
    _steps.add(step);
    return this;
  }

  GameCubitTestApi _onItsWay(String name, Future<void> Function(_Cubit) send) {
    _step(name, (cubit) => _inFlight.add(send(cubit)));
    _somethingIsOnItsWay = true;
    return this;
  }

  void _beforeTheWhen(String name) {
    if (_cubit != null || _refusal != null) {
      throw StateError('$name: it goes before the when…');
    }
  }

  _Cubit get _built => _cubit ?? fail('No when… ran yet');

  _Screen get _screen => _built.state;

  _Ready get _ready => switch (_screen) {
    final _Ready ready => ready,
    final other => fail('The game is not on screen: $other'),
  };

  VariantProgress? get _savedProgress => (_progress ?? fail('No when… ran yet'))
      .savedAt(ProfileId.guest, _key.game);

  Board<FakeCoord, FakeCell> get _emptyBoard =>
      Board.of(const FakeTopology(), ShapeSpec('rectangle', [_cells, 1]));

  static FakeCoord _at(int cell) => FakeCoord(cell, 0);

  static FakeMove _on(int cell) => FakeMove(_at(cell));
}

/// A save that waits until the test lets it go, and then saves.
final class _HeldSave implements ICommandService<GameResult, VariantProgress> {
  _HeldSave(this._save);

  final ICommandService<GameResult, VariantProgress> _save;
  final _released = Completer<void>();

  /// Whether the save is still waiting.
  bool get isHeld => !_released.isCompleted;

  /// Lets the save go on.
  void release() {
    if (isHeld) _released.complete();
  }

  @override
  Future<Either<AppFailure, VariantProgress>> execute(
    GameResult command,
  ) async {
    await _released.future;
    return _save.execute(command);
  }
}

/// Counts the games asked for and, with [failAfterFirst], fails every
/// one after the first.
final class _Counted<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  _Counted(this._inner, {required this.onCall, this.failAfterFirst = false});

  final ICommandService<TCommand, TResult> _inner;
  final void Function(TCommand command) onCall;
  final bool failAfterFirst;
  int _calls = 0;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    onCall(command);
    if (failAfterFirst && command is StartNew && _calls++ > 0) {
      throw const PersistenceException();
    }
    return _inner.execute(command);
  }
}

/// A move that waits until [release] before it is played.
final class _HeldMove
    implements
        ICommandService<FakeMove, GameTurnOutcome<FakeCoord, FakeState>> {
  _HeldMove(this._move);

  final ICommandService<FakeMove, GameTurnOutcome<FakeCoord, FakeState>> _move;
  final _released = Completer<void>();

  /// Lets the move go on.
  void release() {
    if (!_released.isCompleted) _released.complete();
  }

  @override
  Future<Either<AppFailure, GameTurnOutcome<FakeCoord, FakeState>>> execute(
    FakeMove command,
  ) async {
    await _released.future;
    return _move.execute(command);
  }
}

/// A use case that always throws [error], as a broken device or a bug
/// would.
final class _Throwing<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  _Throwing(this.error);

  final Object error;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async =>
      throw error;
}

final class _HeldCommand<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  _HeldCommand(this._inner);

  final ICommandService<TCommand, TResult> _inner;
  final _released = Completer<void>();

  void release() {
    if (!_released.isCompleted) _released.complete();
  }

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    await _released.future;
    return _inner.execute(command);
  }
}
