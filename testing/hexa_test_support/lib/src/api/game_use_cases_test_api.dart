import 'dart:async';

import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_level_repository.dart';
import '../application/fake_logger.dart';
import '../application/fake_profile_repository.dart';
import '../application/fake_progress_repository.dart';
import '../application/fake_saved_game_repository.dart';
import '../application/fake_spend_ledger_repository.dart';
import '../application/fake_unit_of_work.dart';
import '../application/fake_wallet_reader.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_clock.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_variant_family.dart';
import '../mothers/level_mother.dart';
import '../mothers/profile_mother.dart';
import '../mothers/spend_entry_mother.dart';

/// The game use cases as a test sees them (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain, `when…` plays, checks a move or starts a game,
/// and `then…` checks what is visible afterwards. This class builds the
/// game, the use cases and their doubles (D-56), so a constructor that
/// changes is fixed here and in no test (Martin, cap. 28, p. 252).
///
/// The game is a row of cells played with [FakeRules]: a move puts a piece
/// on an empty cell, a full board is a defeat, and a cell is named by its
/// index in the row. The game is built on the first `given…` or `when…` that
/// needs it, and closed when the test ends. Starting or continuing a game
/// replaces it with the one the use case returns.
final class GameUseCasesTestApi {
  static const _gameKey = GameKey('fake-game', 'fake-shape');
  final _profiles = FakeProfileRepository();
  late final _owner = GameOwner(_profiles, _gameKey);
  bool _started = false;
  ProfileId _active = ProfileId.guest;

  // Where the active profile keeps its game (D-243).
  SavedGameKey get _key => SavedGameKey(_active, _gameKey);

  final _savedGames = FakeSavedGameRepository<FakeState>();

  int _cells = 3;
  int? _undoLimit;
  bool _allowsRedo = false;
  FakeRules _rules = FakeRules();
  Map<String, int>? _levels;
  final Set<String> _withdrawn = {};
  final Set<String> _downloadedOnly = {};
  bool _newGamesFail = false;
  ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _activeSession;
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _previousSession;
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _detachedSession;
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _lastSession;
  bool _disposeMidStart = false;
  bool _ownerChangesMidStart = false;
  bool _awaitingPaymentThrows = false;
  Completer<void>? _pendingTurnCompleter;
  Either<AppFailure, EndRescueOutcome<FakeCoord, FakeState>>? _endRescue;
  SavedGame<FakeState>? _earlierSave;
  MoveResult<FakeCoord, FakeState>? _result;
  RejectionReason? _reason;
  FakeState? _stateBeforeTheCheck;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _start;
  Object? _error;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _undo;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _redo;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _continued;
  Either<AppFailure, GameSnapshot<FakeCoord, FakeState>>? _phaseChange;
  final _clock = FakeClock();
  bool _timed = false;
  bool? _hasSavedGame;

  final _spends = FakeSpendLedgerRepository();
  final _powerUnit = FakeUnitOfWork();
  var _spendSequence = 0;
  bool _saves = true;
  Either<AppFailure, MoveResult<FakeCoord, FakeState>>? _powerResult;
  final List<int> _balances = [];

  // Only the balance matters to a game, so the use cases read a double of
  // the wallet, not `GetWalletUseCase` and its ports (#370).
  late final _wallet = FakeWalletReader(
    _spends,
    ShopCatalog([
      for (final power in [FakePower.clear, FakePower.wait])
        ShopItem(
          id: power.spec.id,
          power: power.spec.id,
          kind: ShopItemKind.power,
          price: 35,
          order: 1,
          name: const {'en': 'Power', 'es': 'Poder'},
        ),
    ]),
  );

  /// The active profile earned [jars] of honey and bought [units] uses of
  /// the power that clears a cell.
  GameUseCasesTestApi givenPowerFunds({int jars = 0, int units = 0}) {
    _wallet.earn(_active, jars);
    if (units > 0) {
      _spends.keep(_active, [
        SpendEntryMother.purchase(
          FakePower.clear.spec.id,
          jars: 0,
          units: units,
        ),
      ]);
    }
    return this;
  }

  GameUseCasesTestApi givenTheLastRescueOnlyWaits() {
    _spends.keep(_active, [
      SpendEntryMother.purchase(FakePower.wait.spec.id, jars: 0),
    ]);
    return this;
  }

  GameUseCasesTestApi givenTheGameDoesNotSave() {
    _saves = false;
    return this;
  }

  GameUseCasesTestApi givenTheSpendCannotBeWritten() {
    _spends.failAppends = true;
    return this;
  }

  bool _powerTurnThrows = false;

  GameUseCasesTestApi givenThePowerTurnThrows() {
    _powerTurnThrows = true;
    return this;
  }

  Future<GameUseCasesTestApi> givenThePlayerIsOfferedRescue() async {
    await whenThePlayerPlays(0);
    expect(_game.engine.phase, const RescuePhase());
    return this;
  }

  Future<GameUseCasesTestApi> givenThePlayerUsedAPaidPower() async {
    givenTheCellIsTaken(0);
    await whenThePlayerUsesPower();
    expect(_game.engine.state.powersUsed, 1);
    return this;
  }

  Future<void> whenThePlayerUsesPower({int cell = 0}) =>
      _usePower(FakePower.clear, cell);

  Future<void> whenThePlayerUsesTheLastRescue() => _usePower(FakePower.wait, 0);

  Future<void> _usePower(FakePower power, int cell) async {
    _ensureActive();
    final owner = await _ownerOfTheGame();
    _powerResult =
        (await _guard(
              UsePowerUseCase(
                _holder,
                _savedGames,
                owner,
                _wallet,
                _spends,
                _powerUnit,
                _clock,
                () => 'power-${++_spendSequence}',
                saves: _saves,
              ),
            ).execute((
              powerId: power.spec.id,
              move: FakeMove.usePower(power, _cellAt(cell)),
            )))
            .map((turn) => turn.move);
  }

  Future<void> whenThePlayerTriesThreePowers() async {
    for (var i = 0; i < 3; i++) {
      await whenThePlayerUsesPower(cell: i);
      _balances.add((await _wallet.forProfile(_active)).balance);
    }
  }

  Future<List<SpendEntry>> get _powerSpends async =>
      (await _spends.all(_active))
          .where((entry) => entry.kind == SpendKind.power)
          .toList();

  Future<void> thenInventoryWasSpentBeforeHoney() async {
    expect(_balances, [40, 5, 5]);
    expect((await _powerSpends).map((entry) => (entry.jars, entry.units)), [
      (0, -1),
      (35, 0),
    ]);
    expect(_game.engine.state.powersUsed, 2);
    expect(_game.engine.state.board.cell(_cellAt(2)), isNotNull);
    expect(
      _powerResult,
      const Left<AppFailure, MoveResult<FakeCoord, FakeState>>(
        RuleFailure(UsePowerUseCase.cannotPay),
      ),
    );
  }

  void thenThePowerRestoredPlay() {
    expect(_game.engine.phase, const PlayingPhase());
    expect(_game.engine.state.board.cell(_cellAt(0)), isNull);
    thenTheSavedGameIsTheCurrentOne();
  }

  Future<void> thenTheLastRescueWasSpentAndTheGameEnded() async {
    expect(
      _powerResult,
      isA<Right<AppFailure, MoveResult<FakeCoord, FakeState>>>(),
    );
    expect((await _powerSpends).single.units, -1);
    expect(_game.engine.state.powersUsed, 1);
    thenTheRescueEnded();
    thenThereIsNoSavedGame();
  }

  void thenTheGameEndedDirectly() {
    expect(
      _result,
      isA<AcceptedMove<FakeCoord, FakeState>>().having(
        (move) => move.outcome,
        'outcome',
        const Defeat(),
      ),
    );
    expect(
      _result!.events.whereType<PhaseChanged<FakeCoord>>().map(
        (event) => event.to,
      ),
      [const ResolvingPhase(), const GameOverPhase()],
    );
    thenTheRescueEnded();
  }

  void thenTheRescueEnded() {
    expect((_lastSession ?? _game).engine.phase, const GameOverPhase());
  }

  Future<void> thenTheInvalidPowerWasFree() async {
    expect(
      _powerResult,
      isA<Right<AppFailure, MoveResult<FakeCoord, FakeState>>>().having(
        (right) => right.value,
        'move',
        isA<RejectedMove<FakeCoord, FakeState>>(),
      ),
    );
    expect(await _powerSpends, isEmpty);
  }

  Future<void> thenNeitherPlayerSpentAPower() async {
    await thenThePowerDidNotCommit();
    final original = await _spends.all(_owner.key.profile);
    expect(original.where((entry) => entry.kind == SpendKind.power), isEmpty);
  }

  Future<void> thenThePowerDidNotCommit() async {
    expect(
      _powerResult,
      isA<Left<AppFailure, MoveResult<FakeCoord, FakeState>>>(),
    );
    expect(_game.engine.state.powersUsed, 0);
    expect(_game.engine.state.board.cell(_cellAt(0)), isNotNull);
    expect(await _powerSpends, isEmpty);
  }

  Future<void> thenUndoKeptThePowerSpend({required int jars}) async {
    expect(_game.engine.state.board.cell(_cellAt(0)), isNotNull);
    expect(_game.engine.state.powersUsed, 1);
    expect((await _powerSpends).single.jars, jars);
    expect(
      (await _wallet.forProfile(_active)).units(FakePower.clear.spec.id),
      0,
    );
  }

  Future<void> thenThePowerWasBlockedWithoutSaving() async {
    expect(
      _powerResult,
      const Left<AppFailure, MoveResult<FakeCoord, FakeState>>(
        RuleFailure(UsePowerUseCase.savingRequired),
      ),
    );
    await thenThePowerDidNotCommit();
  }

  /// The guest, who started the game, can pay a rescue, so its game waits
  /// in rescue though the account active now cannot pay (RN-POD-20, D-243).
  void thenTheGuestIsOfferedRescue() {
    expect(_game.engine.phase, const RescuePhase());
    expect(
      _savedGames
          .savedAt(const SavedGameKey(ProfileId.guest, _gameKey))
          ?.inRescue,
      isTrue,
    );
  }

  /// The game is a row of [cells] empty cells (3 if no test says otherwise).
  GameUseCasesTestApi givenAGameOf(int cells) {
    _beforeTheGameStarts('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// A defeat can be rescued with a power (RN-POD-20).
  GameUseCasesTestApi givenRescuePowers({int limit = 2}) {
    _beforeTheGameStarts('givenRescuePowers');
    _rules = FakeRules(
      powers: FakePowers(limit: limit),
      onApply: () {
        if (_powerTurnThrows) throw StateError('power turn failed');
      },
    );
    return this;
  }

  /// The game can undo its last [turns] turns (RN-COM-60), like Merge with
  /// one; without this step it cannot undo (D-33).
  GameUseCasesTestApi givenTheGameCanUndo({int turns = 1}) {
    _beforeTheGameStarts('givenTheGameCanUndo');
    _undoLimit = turns;
    return this;
  }

  /// The game can undo without limit and redo what it undid, like Hexa Fit
  /// (RN-HF-80); without this step it cannot redo.
  GameUseCasesTestApi givenTheGameCanUndoAndRedo() {
    _beforeTheGameStarts('givenTheGameCanUndoAndRedo');
    _allowsRedo = true;
    return this;
  }

  /// The game measures its active time, like Hexa Fit (RN-COM-52).
  GameUseCasesTestApi givenTheGameIsTimed() {
    _beforeTheGameStarts('givenTheGameIsTimed');
    _timed = true;
    return this;
  }

  /// [time] passes on the clock of the game.
  GameUseCasesTestApi givenTimePasses(Duration time) {
    final _ = _game;
    _clock.advance(time);
    return this;
  }

  /// The device cannot write the saved game (D-172).
  GameUseCasesTestApi givenTheSavedGameCannotBeWritten() {
    _savedGames.failFlushes();
    return this;
  }

  /// The player already paused the game.
  Future<GameUseCasesTestApi> givenTheGameWasPaused() async {
    await whenThePlayerPauses();
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31).
  GameUseCasesTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheGameStarts('givenEveryMoveWins');
    _rules = FakeRules(victoryWhen: (_) => true, canContinue: canKeepPlaying);
    return this;
  }

  /// The game is played by levels (D-125): [levels] maps each level id to
  /// the number of cells of its board.
  GameUseCasesTestApi givenTheLevels(Map<String, int> levels) {
    _notBoth();
    _levels = levels;
    return this;
  }

  /// The level [id] of [givenTheLevels] is still in the factory's catalog
  /// but no longer among the bundled or downloaded levels: the server
  /// withdrew it after the list was shown (D-167).
  GameUseCasesTestApi givenTheLevelIsNoLongerAvailable(String id) {
    _checkLevel(id);
    _withdrawn.add(id);
    return this;
  }

  /// The level [id] of [givenTheLevels] was downloaded, not bundled
  /// (LVL-01).
  GameUseCasesTestApi givenTheLevelWasDownloaded(String id) {
    _checkLevel(id);
    _downloadedOnly.add(id);
    return this;
  }

  /// A new game cannot be built (its board would have no cells). Not with
  /// [givenTheLevels], whose boards have the width of their level.
  GameUseCasesTestApi givenNewGamesCannotBeCreated() {
    _newGamesFail = true;
    _notBoth();
    return this;
  }

  /// The game, as it is now, was saved before the next move.
  GameUseCasesTestApi givenAnEarlierSavedGame() {
    final earlier = _game.snapshot();
    _savedGames.scheduleSave(_key, earlier);
    _earlierSave = earlier;
    return this;
  }

  /// The game started with the profile that is active now, which owns it
  /// from then on (D-243).
  Future<GameUseCasesTestApi> givenTheGameStarted() async {
    await _owner.resolve();
    _started = true;
    return this;
  }

  /// An account signs in and is the active profile from now on (D-243).
  GameUseCasesTestApi givenAnAccountSignsIn() {
    final account = ProfileMother.account();
    _profiles.keep(account);
    _active = account.id;
    return this;
  }

  /// The account signs out and the guest is the active profile again
  /// (D-243).
  GameUseCasesTestApi givenTheAccountSignsOut() {
    _profiles.activateTheGuest();
    _active = ProfileId.guest;
    return this;
  }

  /// [cell] already has a piece, put there without saving the game.
  GameUseCasesTestApi givenTheCellIsTaken(int cell) {
    _game.engine.submit(_moveOn(cell));
    return this;
  }

  /// Each save of the game waits until the repository writes its queue,
  /// as on the device (D-37).
  GameUseCasesTestApi givenSavingTheGameWaits() {
    _savedGames.holdSaves();
    return this;
  }

  Future<GameUseCasesTestApi> givenANewGameStarted({String? level}) async {
    await whenANewGameStarts(level: level);
    return this;
  }

  GameUseCasesTestApi givenTheSessionDisposesMidStart() {
    _disposeMidStart = true;
    return this;
  }

  GameUseCasesTestApi givenTheOwnerChangesMidStart() {
    _ownerChangesMidStart = true;
    return this;
  }

  GameUseCasesTestApi givenAwaitingPaymentThrows() {
    _awaitingPaymentThrows = true;
    return this;
  }

  GameUseCasesTestApi givenATurnIsPending() {
    _ensureActive();
    final completer = _pendingTurnCompleter = Completer<void>();
    unawaited(_holder.runTurn(() => completer.future));
    return this;
  }

  Future<GameUseCasesTestApi> givenThePlayerReachedRescue() async {
    await whenThePlayerPlays(0);
    return this;
  }

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) async {
    _ensureActive();
    final applyMove = ApplyMoveUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
      wallet: _wallet,
      saves: _saves,
    );
    _result = (await applyMove.execute(_moveOn(cell)).right).move;
  }

  /// The player chooses to keep playing after the victory (RN-COM-31).
  Future<void> whenThePlayerKeepsPlaying() async {
    _ensureActive();
    _continued = await ContinuePlayingUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
    ).execute(());
  }

  /// The player pauses, or the app goes to the background (RN-COM-32).
  Future<void> whenThePlayerPauses() async {
    _ensureActive();
    _phaseChange = await _guard(
      PauseGameUseCase(_holder, _savedGames, await _ownerOfTheGame()),
    ).execute(());
  }

  Future<void> whenThePlayerPausesWhileTurnIsPending() async {
    _ensureActive();
    final pause = _guard(
      PauseGameUseCase(_holder, _savedGames, await _ownerOfTheGame()),
    ).execute(());
    _pendingTurnCompleter?.complete();
    _phaseChange = await pause;
  }

  /// The player resumes the paused game.
  Future<void> whenThePlayerResumes() async {
    _ensureActive();
    _phaseChange = await ResumeGameUseCase(_holder).execute(());
  }

  /// The player leaves the game for good (RN-COM-35).
  Future<void> whenThePlayerLeaves() async {
    _ensureActive();
    _lastSession = _holder.currentSession;
    await LeaveGameUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
    ).execute(()).right;
  }

  Future<void> whenThePlayerEndsRescue() async {
    _ensureActive();
    _endRescue = await EndRescueUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
    ).execute(());
  }

  /// The home asks whether there is a game to continue (D-218).
  Future<void> whenItIsAskedForASavedGame() async {
    _hasSavedGame = await HasSavedGameUseCase(
      _savedGames,
      _profiles,
    ).execute(_gameKey).right;
  }

  /// The repository writes the saves that were waiting (D-37).
  Future<void> whenTheWaitingSavesAreWritten() => _savedGames.flush();

  /// The player already undid the last turn.
  Future<GameUseCasesTestApi> givenThePlayerHasUndone() async {
    await whenThePlayerUndoes();
    return this;
  }

  /// The player redoes the last undone turn.
  Future<void> whenThePlayerRedoes() async {
    _ensureActive();
    _redo = await RedoMoveUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
    ).execute(());
  }

  /// The player undoes the last turn.
  Future<void> whenThePlayerUndoes() async {
    _ensureActive();
    _undo = await UndoMoveUseCase(
      _holder,
      _savedGames,
      await _ownerOfTheGame(),
    ).execute(());
  }

  /// The screen asks whether a piece could go on [cell], without playing it
  /// (D-138).
  Future<void> whenThePlayerChecks(int cell) async {
    _ensureActive();
    _stateBeforeTheCheck = _game.engine.state;
    _reason = await CheckMoveUseCase(_holder).execute(_moveOn(cell)).right;
  }

  /// The player starts a new game, on [level] if the game is played by
  /// levels.
  Future<void> whenANewGameStarts({String? level}) =>
      _startWith(StartNew(NewGameOptions(seed: 1, levelId: level)));

  /// The player continues the saved game (RN-COM-34).
  Future<void> whenTheSavedGameIsContinued() =>
      _startWith(const ContinueSaved());

  /// The game is paused and the use case answered so (RN-COM-31).
  void thenThePauseIsAnswered() {
    expect(
      _phaseChange,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (r) => r.value.phase,
        'phase',
        const PausedPhase(),
      ),
    );
    expect(_game.engine.phase, const PausedPhase());
  }

  /// The game is being played again, and the use case answered so.
  void thenTheResumeIsAnswered() {
    expect(
      _phaseChange,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (r) => r.value.phase,
        'phase',
        const PlayingPhase(),
      ),
    );
    expect(_game.engine.phase, const PlayingPhase());
  }

  /// The game stayed in [phase], which cannot be paused.
  void thenTheGameStaysIn(GamePhase phase) {
    expect(
      _phaseChange,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (r) => r.value.phase,
        'phase',
        phase,
      ),
    );
    expect(_game.engine.phase, phase);
  }

  /// The pause answered that the game could not be written, and the game is
  /// still paused (D-172).
  void thenThePauseFailsToSave() {
    expect(
      _phaseChange,
      const Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>(
        PersistenceFailure(),
      ),
    );
    expect(_game.engine.phase, const PausedPhase());
  }

  /// The last move was rejected because the game takes no moves (RN-COM-24).
  void thenTheMoveIsRejectedBecauseTheGameIsNotBeingPlayed() {
    expect(
      _result,
      isA<RejectedMove<FakeCoord, FakeState>>().having(
        (move) => move.reason,
        'reason',
        isA<NotAcceptingMoves>(),
      ),
    );
  }

  /// The saved game has [time] of active time (RN-COM-33, 52).
  void thenTheSavedActiveTimeIs(Duration time) {
    expect(_savedGames.savedAt(_key)?.activeTime, time);
  }

  /// The active time of the game is [time].
  void thenTheActiveTimeIs(Duration time) {
    expect(_game.timer?.activeTime, time);
  }

  /// The last move was played.
  void thenTheMoveIsAccepted() {
    expect(_result, isA<AcceptedMove<FakeCoord, FakeState>>());
  }

  /// The last move was played and it lost the game.
  void thenTheGameIsLost() {
    expect(
      _result,
      isA<AcceptedMove<FakeCoord, FakeState>>().having(
        (move) => move.outcome,
        'outcome',
        isA<Defeat>(),
      ),
    );
  }

  /// The last move was rejected because [cell] already had a piece.
  void thenTheMoveIsRejectedBecauseTheCellIsTaken(int cell) {
    expect(
      _result,
      isA<RejectedMove<FakeCoord, FakeState>>().having(
        (move) => move.reason,
        'reason',
        CellOccupied(_cellAt(cell)),
      ),
    );
  }

  /// The undo worked: it gave the game as it is now, and [cell] is empty
  /// again (RN-COM-61).
  void thenTheCellIsEmptyAgain(int cell) {
    final undone = _undo;
    expect(
      undone,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>(),
      reason: 'not undone',
    );
    if (undone case Right(:final value)) {
      expect(value.state, _game.engine.state);
      expect(value.state.board.cell(_cellAt(cell)), isNull);
    }
  }

  /// The game is being played again after the victory.
  void thenTheGameGoesOnAfterTheVictory() {
    expect(
      _continued,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (r) => r.value.phase,
        'phase',
        const PlayingPhase(),
      ),
    );
    expect(_game.engine.phase, const PlayingPhase());
  }

  /// Keeping playing was refused: the game is not at a victory that lets
  /// the player go on.
  void thenThePlayerCannotKeepPlaying() {
    expect(
      _continued,
      isA<Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (left) => left.value,
        'failure',
        const RuleFailure(ContinuePlayingUseCase.cannotContinue),
      ),
    );
  }

  /// The undo was refused because there was no turn to undo, and the game
  /// did not change.
  void thenThereIsNothingToUndo() {
    expect(
      _undo,
      isA<Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (left) => left.value,
        'failure',
        const RuleFailure(UndoMoveUseCase.nothingToUndo),
      ),
    );
  }

  /// The redo worked: it gave the game as it is now, and [cell] has its
  /// piece again (RN-COM-61).
  void thenTheCellIsTakenAgain(int cell) {
    final redone = _redo;
    expect(
      redone,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>(),
      reason: 'not redone',
    );
    if (redone case Right(:final value)) {
      expect(value.state, _game.engine.state);
      expect(value.state.board.cell(_cellAt(cell)), isNotNull);
    }
  }

  /// The redo was refused because there was no turn to redo.
  void thenThereIsNothingToRedo() {
    expect(
      _redo,
      isA<Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (left) => left.value,
        'failure',
        const RuleFailure(RedoMoveUseCase.nothingToRedo),
      ),
    );
  }

  /// The checked move would be played: nothing stops it.
  void thenTheMoveWouldBePlayed() {
    expect(_reason, isNull);
  }

  /// The checked move would be rejected because [cell] already has a piece.
  void thenTheMoveWouldBeRejectedBecauseTheCellIsTaken(int cell) {
    expect(_reason, CellOccupied(_cellAt(cell)));
  }

  /// Checking the move left the game exactly as it was, still in play.
  void thenTheGameIsAsItWas() {
    expect(identical(_game.engine.state, _stateBeforeTheCheck), isTrue);
    expect(_game.engine.phase, const PlayingPhase());
  }

  /// The game that was started or continued is in play.
  void thenTheGameIsBeingPlayed() {
    expect(_startedGame?.phase, isA<PlayingPhase>());
  }

  /// The game that was continued is paused, waiting for the player to resume
  /// it (D-111).
  void thenTheGameIsPaused() {
    expect(_startedGame?.phase, isA<PausedPhase>());
  }

  /// The game that was started is on the board of [level] (D-125).
  void thenTheGameIsAtLevel(String level) {
    expect(
      _startedGame?.state,
      isA<FakeLevelState>().having((s) => s.levelId, 'levelId', level),
    );
  }

  /// The game that was continued goes on from the state of
  /// [givenAnEarlierSavedGame].
  void thenTheGameGoesOnFromTheSavedOne() {
    final earlier = _earlierSave;
    expect(earlier, isNotNull, reason: 'no earlier saved game was given');
    expect(_startedGame?.state, earlier?.state);
  }

  void thenThePreviousSessionWasClosedOnce() {
    final prev = _previousSession;
    expect(prev, isNotNull);
    expect(prev!.engine.isClosed, isTrue);
    expect(_holder.currentSession, isNot(same(prev)));
  }

  void thenTheStartedSessionWasRejectedAndClosedOnce() {
    expect(
      _start,
      const Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>(
        RuleFailure(ActiveGameSession.noActiveSession),
      ),
    );
    expect(_holder.hasSession, isFalse);
    if (_detachedSession != null) {
      expect(_detachedSession?.engine.isClosed, isTrue);
    }
  }

  void thenStartingFailedWithOwnerChanged() {
    expect(
      _start,
      const Left<AppFailure, GameSnapshot<FakeCoord, FakeState>>(
        RuleFailure(GameOwner.changed),
      ),
    );
    expect(
      _savedGames.savedAt(const SavedGameKey(ProfileId.guest, _gameKey))?.state,
      _earlierSave?.state,
    );
  }

  void thenStartingThrewAndClosedDetachedSessionOnce() {
    expect(_error, isNotNull);
    expect(_detachedSession, isNotNull);
    expect(_detachedSession!.engine.isClosed, isTrue);
  }

  void thenThePreviousSessionRemainsActive() {
    expect(_holder.hasSession, isTrue);
    expect(_holder.currentSession?.engine.isClosed, isFalse);
    expect(_owner.key.profile, _active);
  }

  void thenTheRescueEndedInGameOver() {
    expect(
      _endRescue,
      isA<Right<AppFailure, EndRescueOutcome<FakeCoord, FakeState>>>().having(
        (r) => r.value.snapshot.phase,
        'phase',
        const GameOverPhase(),
      ),
    );
    expect(_game.engine.phase, const GameOverPhase());
    expect(_savedGames.savedAt(_key), isNull);
  }

  /// Starting the game failed because its board could not be built: no game
  /// was created.
  void thenStartingFails() {
    expect(_error, isA<ArgumentError>());
  }

  /// The game did not start because its level is no longer there
  /// (D-167).
  void thenTheLevelIsNotFound() {
    expect(
      _start,
      isA<Left<AppFailure, Object?>>().having(
        (left) => left.value,
        'failure',
        const RuleFailure(StartGameUseCase.levelNotFound),
      ),
    );
  }

  /// The game could not be continued because none was saved (RN-COM-34).
  void thenThereIsNoGameToContinue() {
    expect(
      _start,
      isA<Left<AppFailure, Object?>>().having(
        (left) => left.value,
        'failure',
        const RuleFailure(StartGameUseCase.noSavedGame),
      ),
    );
  }

  /// The saved game is the game as it is now.
  void thenTheSavedGameIsTheCurrentOne() {
    expect(_savedGames.savedAt(_key)?.state, _game.engine.state);
  }

  /// The current save will offer rescue on continuation (RN-POD-22).
  void thenTheSavedGameOffersRescue() {
    expect(_savedGames.savedAt(_key)?.inRescue, isTrue);
  }

  /// The saved game can undo [turns] turns, as the game can now: its
  /// history does not have the undone turn (D-113).
  void thenTheSavedGameCanUndo(int turns) {
    expect(_savedGames.savedAt(_key)?.undo?.undoStates, hasLength(turns));
  }

  /// The saved game can redo [turns] turns, as the game can now: its
  /// history has the turn that was redone no more (D-113).
  void thenTheSavedGameCanRedo(int turns) {
    expect(_savedGames.savedAt(_key)?.undo?.redoStates, hasLength(turns));
  }

  /// The game was redone and the save is still waiting: the answer did not
  /// wait for it (D-37).
  void thenTheRedoAnsweredBeforeTheSave() {
    expect(_redo, isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>());
    expect(_savedGames.savedAt(_key)?.state, isNot(_game.engine.state));
  }

  /// The game was undone and the save is still waiting: the answer did not
  /// wait for it (D-37).
  void thenTheUndoAnsweredBeforeTheSave() {
    expect(_undo, isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>());
    expect(_savedGames.savedAt(_key)?.state, isNot(_game.engine.state));
  }

  /// The game went on after the victory and its save is still waiting:
  /// the answer did not wait for it (D-37).
  void thenTheGameWentOnBeforeTheSave() {
    expect(
      _continued,
      isA<Right<AppFailure, GameSnapshot<FakeCoord, FakeState>>>().having(
        (r) => r.value.phase,
        'phase',
        const PlayingPhase(),
      ),
    );
    expect(_savedGames.savedAt(_key), isNull);
  }

  /// The answer to whether there is a game to continue is [expected].
  void thenThereIsAGameToContinue(bool expected) {
    expect(_hasSavedGame, expected);
  }

  /// There is no saved game left to continue.
  void thenThereIsNoSavedGame() {
    expect(_savedGames.savedAt(_key), isNull);
  }

  /// The guest still has the game it saved, though another profile played
  /// (D-243, RN-COM-35).
  void thenTheGuestStillHasItsSavedGame() {
    expect(
      _savedGames.savedAt(const SavedGameKey(ProfileId.guest, _gameKey)),
      isNotNull,
    );
  }

  /// The game of the guest was not saved: another profile played it
  /// (D-243).
  void thenTheGuestHasNoSavedGame() {
    expect(
      _savedGames.savedAt(const SavedGameKey(ProfileId.guest, _gameKey)),
      isNull,
    );
  }

  /// The owner of the game being played: the profile active now, as if the
  /// game had just started (D-243).
  Future<GameOwner> _ownerOfTheGame() async {
    if (!_started) await _owner.resolve();
    return _owner;
  }

  /// The saved game is still the one of [givenAnEarlierSavedGame].
  void thenTheSavedGameIsTheEarlierOne() {
    final earlier = _earlierSave;
    expect(earlier, isNotNull, reason: 'no earlier saved game was given');
    expect(_savedGames.savedAt(_key)?.state, earlier?.state);
  }

  ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState> get _holder {
    final existing = _activeSession;
    if (existing != null) return existing;
    final created = ActiveGameSession<FakeCoord, FakeCell, FakeMove, FakeState>(
      completionFor: _awaitingPaymentThrows
          ? (session) {
              final completion = GameCompletion<FakeState>(
                _savedGames,
                _key,
                FakeUnitOfWork(),
                SaveProgressUseCase(
                  FakeProgressRepository(),
                  _owner,
                  _clock,
                  FakeUnitOfWork(),
                ),
                (_, _, _) => null,
                () {},
                () {},
                _NoopFinishCommand(),
              );
              completion.deferPayment(
                () async => throw StateError('queue failed'),
              );
              return completion;
            }
          : null,
    );
    _activeSession = created;
    addTearDown(created.dispose);
    return created;
  }

  void _ensureActive() {
    if (_holder.hasSession) return;
    final session = _withTimer(
      FakeVariantFamily(
        width: _cells,
        undoLimit: _undoLimit,
        allowsRedo: _allowsRedo,
        rules: () => _rules,
      ).createSession(NewGameOptions(seed: 1)),
    );
    unawaited(_holder.install(session));
  }

  /// The game in play: the one a use case started, or else a new row of
  /// [_cells] cells, whatever the `given…` say about the next new games.
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> get _game {
    _ensureActive();
    return _holder.currentSession!;
  }

  /// [session] with a timer over the clock of the test, if the game is
  /// timed. A timed game of this API cannot undo.
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> _withTimer(
    GameSession<FakeCoord, FakeCell, FakeMove, FakeState> session,
  ) => _timed
      ? GameSession(session.engine, timer: ActiveTimer(session.engine, _clock))
      : session;

  /// [useCase] behind the aspect that turns an exception into a failure, as
  /// the composition root wraps it.
  ICommandService<TCommand, TResult> _guard<TCommand, TResult>(
    ICommandService<TCommand, TResult> useCase,
  ) => ExceptionAspect(useCase, FakeLogger(), name: 'game-use-cases-test');

  Future<void> _startWith(StartOptions options) async {
    _previousSession = _holder.currentSession;
    final family = FakeVariantFamily(
      width: _newGamesFail ? 0 : _cells,
      levels: _levels,
      rules: () => _rules,
    );
    final startGame = StartGameUseCase(
      family,
      _savedGames,
      _owner,
      _holder,
      levels: _levelRepository(),
    );
    try {
      if (_disposeMidStart) {
        final pending = startGame.execute(options);
        await _holder.dispose();
        final start = await pending;
        _start = start;
        _detachedSession = family.createdSessions.lastOrNull;
        return;
      }
      if (_ownerChangesMidStart) {
        final pending = startGame.execute(options);
        givenAnAccountSignsIn();
        _start = await pending;
        _detachedSession = family.createdSessions.lastOrNull;
        return;
      }
      final start = await startGame.execute(options);
      _start = start;
      _detachedSession = family.createdSessions.lastOrNull;
    } on Object catch (error) {
      _error = error;
      _detachedSession = family.createdSessions.lastOrNull;
    }
  }

  /// The levels of [givenTheLevels] as the device has them, or `null` if
  /// the game is not played by levels.
  FakeLevelRepository? _levelRepository() {
    final levels = _levels;
    if (levels == null) return null;
    final present = [
      for (final (index, id) in levels.keys.indexed)
        if (!_withdrawn.contains(id))
          (id, LevelMother.level(id: id, order: index + 1)),
    ];
    return FakeLevelRepository(
      bundled: [
        for (final (id, level) in present)
          if (!_downloadedOnly.contains(id)) level,
      ],
      downloaded: [
        for (final (id, level) in present)
          if (_downloadedOnly.contains(id)) level,
      ],
    );
  }

  /// The snapshot the last start or continue returned; the test fails if it
  /// threw or returned a failure.
  GameSnapshot<FakeCoord, FakeState>? get _startedGame {
    expect(_error, isNull, reason: 'starting the game threw $_error');
    final start = _start;
    expect(start, isA<Right<AppFailure, Object?>>(), reason: 'no game started');
    return switch (start) {
      Right(:final value) => value,
      _ => null,
    };
  }

  void _checkLevel(String id) {
    if (!(_levels?.containsKey(id) ?? false)) {
      throw StateError('$id is not one of givenTheLevels');
    }
  }

  void _notBoth() {
    if (_newGamesFail && _levels != null) {
      throw StateError(
        'givenNewGamesCannotBeCreated does not apply to games by levels',
      );
    }
  }

  void _beforeTheGameStarts(String given) {
    if (_holder.hasSession) {
      throw StateError('$given must come before the game starts');
    }
  }

  static FakeCoord _cellAt(int cell) => FakeCoord(cell, 0);

  static FakeMove _moveOn(int cell) => FakeMove(_cellAt(cell));
}

final class _NoopFinishCommand
    implements ICommandService<GameResult?, VariantProgress?> {
  @override
  Future<Either<AppFailure, VariantProgress?>> execute(
    GameResult? command,
  ) async => const Right(null);
}
