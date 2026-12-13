import 'package:hexa_engine/hexa_engine.dart';

import 'fake_cell.dart';
import 'fake_coord.dart';
import 'fake_rules.dart';
import 'fake_topology.dart';

/// A variant family over [FakeRules] for the use case tests (D-56).
///
/// A new game is an empty board of [width] × 1 cells; a saved game comes
/// back paused (D-111), so a test tells the two apart by the game it gets.
///
/// With [undoLimit] its sessions can undo that many turns, like Merge (1,
/// RN-HM-80); without it they cannot undo (D-33).
///
/// With [levels] it is played by levels, like Fit and Sort (D-125): the
/// catalog maps each level id to its board width, a new game looks up
/// `NewGameOptions.levelId` there and its state is a [FakeLevelState]; a
/// missing or unknown id throws an [ArgumentError]. Without [levels] it
/// ignores `levelId`.
final class FakeVariantFamily
    implements VariantFamily<FakeCoord, FakeCell, FakeMove, FakeState> {
  /// A family whose games have [width] cells, or the width of their level
  /// in [levels], and are played with the rules that [rules] builds (by
  /// default, plain [FakeRules]).
  FakeVariantFamily({
    this.width = 3,
    this.levels,
    this.undoLimit,
    this.allowsRedo = false,
    this.clock,
    FakeRules Function()? rules,
  }) : _rules = rules ?? FakeRules.new;

  /// The number of cells of a new board when the game is not played by
  /// levels.
  final int width;

  /// The level catalog, from level id to board width, or `null` if the
  /// game is not played by levels.
  final Map<String, int>? levels;

  /// How many turns a session can undo, or `null` if it cannot undo.
  final int? undoLimit;

  /// Whether the sessions can redo an undone turn, like Hexa Fit (RN-HF-80).
  /// Without [undoLimit] they undo without limit.
  final bool allowsRedo;

  /// Optional monotonic clock for [ActiveTimer] in tests.
  final IMonotonicClock? clock;

  final FakeRules Function() _rules;

  /// Every session created or continued by this family, for lifecycle checks.
  final List<GameSession<FakeCoord, FakeCell, FakeMove, FakeState>>
  createdSessions = [];

  @override
  FakeRules createRules() => _rules();

  @override
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> createSession(
    NewGameOptions options,
  ) {
    final rules = createRules();
    final session = _withUndo(
      GameEngine(rules, _initialState(options), powers: rules.powers),
    );
    createdSessions.add(session);
    return session;
  }

  FakeState _initialState(NewGameOptions options) {
    final catalog = levels;
    if (catalog == null) return FakeState(_board(width));
    final levelId = options.levelId;
    final levelWidth = catalog[levelId];
    if (levelId == null || levelWidth == null) {
      throw ArgumentError.value(levelId, 'levelId', 'not in the catalog');
    }
    return FakeLevelState(_board(levelWidth), levelId: levelId);
  }

  Board<FakeCoord, FakeCell> _board(int cells) =>
      Board.of(const FakeTopology(), ShapeSpec('rectangle', [cells, 1]));

  @override
  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> continueSession(
    SavedGame<FakeState> saved,
  ) {
    final rules = createRules();
    final session = _withUndo(
      GameEngine.paused(
        rules,
        saved.state,
        powers: rules.powers,
        inRescue: saved.inRescue,
      ),
    );
    createdSessions.add(session);
    return session;
  }

  GameSession<FakeCoord, FakeCell, FakeMove, FakeState> _withUndo(
    GameEngine<FakeCoord, FakeCell, FakeMove, FakeState> engine,
  ) {
    final timer = switch (clock) {
      final clock? => ActiveTimer(engine, clock),
      null => null,
    };
    return switch (undoLimit) {
      null when !allowsRedo => GameSession(engine, timer: timer),
      final limit => GameSession(
        engine,
        timer: timer,
        undo: UndoHistory(
          engine,
          limit: limit,
          allowsRedo: allowsRedo,
          carryOver: engine.powers == null
              ? null
              : (restored, current) =>
                    restored.after('undo', powersUsed: current.powersUsed),
        ),
      ),
    };
  }
}
