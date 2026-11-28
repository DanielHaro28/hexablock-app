import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:test/test.dart';

import '../application/either_values.dart';
import '../application/fake_saved_game_repository.dart';
import '../engine/fake_cell.dart';
import '../engine/fake_coord.dart';
import '../engine/fake_rules.dart';
import '../engine/fake_topology.dart';

/// The game use cases as a test sees them (D-176, ESTRATEGIA-PRUEBAS §5.1).
///
/// A test only says what happens: `given…` sets the game up and returns this
/// API so the calls chain, `when…` plays, and `then…` checks what is visible
/// afterwards. This class builds the game, the use cases and their doubles
/// (D-56), so a constructor that changes is fixed here and in no test
/// (Martin, cap. 28, p. 252).
///
/// The game is a row of cells played with [FakeRules]: a move puts a piece
/// on an empty cell, a full board is a defeat, and a cell is named by its
/// index in the row. The game is built on the first `given…` or `when…` that
/// needs it, and closed when the test ends.
final class GameUseCasesTestApi {
  static const _key = SavedGameKey(
    ProfileId.guest,
    GameKey('fake-game', 'fake-shape'),
  );

  final _savedGames = FakeSavedGameRepository<FakeState>();

  int _cells = 3;
  FakeRules _rules = FakeRules();
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState>? _session;
  SavedGame<FakeState>? _earlierSave;
  MoveResult<FakeCoord, FakeState>? _result;

  /// The game is a row of [cells] empty cells (3 if no test says otherwise).
  GameUseCasesTestApi givenAGameOf(int cells) {
    _beforeTheGameStarts('givenAGameOf');
    _cells = cells;
    return this;
  }

  /// Every move wins the game; with [canKeepPlaying], the victory lets the
  /// player go on (RN-COM-31).
  GameUseCasesTestApi givenEveryMoveWins({bool canKeepPlaying = false}) {
    _beforeTheGameStarts('givenEveryMoveWins');
    _rules = FakeRules(victoryWhen: (_) => true, canContinue: canKeepPlaying);
    return this;
  }

  /// The game, as it is now, was saved before the next move.
  GameUseCasesTestApi givenAnEarlierSavedGame() {
    final earlier = _game.snapshot();
    _savedGames.scheduleSave(_key, earlier);
    _earlierSave = earlier;
    return this;
  }

  /// [cell] already has a piece, put there without saving the game.
  GameUseCasesTestApi givenTheCellIsTaken(int cell) {
    _game.engine.submit(_moveOn(cell));
    return this;
  }

  /// The player puts a piece on [cell].
  Future<void> whenThePlayerPlays(int cell) async {
    final applyMove = ApplyMoveUseCase(_game, _savedGames, _key);
    _result = await applyMove.execute(_moveOn(cell)).right;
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

  /// The saved game is the game as it is now.
  void thenTheSavedGameIsTheCurrentOne() {
    expect(_savedGames.savedAt(_key)?.state, _game.engine.state);
  }

  /// There is no saved game left to continue.
  void thenThereIsNoSavedGame() {
    expect(_savedGames.savedAt(_key), isNull);
  }

  /// The saved game is still the one of [givenAnEarlierSavedGame].
  void thenTheSavedGameIsTheEarlierOne() {
    final earlier = _earlierSave;
    expect(earlier, isNotNull, reason: 'no earlier saved game was given');
    expect(_savedGames.savedAt(_key)?.state, earlier?.state);
  }

  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> get _game =>
      _session ??= _start();

  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> _start() {
    final board = Board<FakeCoord, FakeCell>.of(
      const FakeTopology(),
      ShapeSpec('rectangle', [_cells, 1]),
    );
    final engine = GameEngine(_rules, FakeState(board));
    addTearDown(engine.close);
    return GameSession(engine);
  }

  void _beforeTheGameStarts(String given) {
    if (_session != null) {
      throw StateError('$given must come before the game starts');
    }
  }

  static FakeCoord _cellAt(int cell) => FakeCoord(cell, 0);

  static FakeMove _moveOn(int cell) => FakeMove(_cellAt(cell));
}
