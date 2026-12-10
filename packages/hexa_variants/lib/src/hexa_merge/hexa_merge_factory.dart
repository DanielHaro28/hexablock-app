import 'package:hexa_engine/hexa_engine.dart';

import 'hexa_merge_rules.dart';
import 'merge_modifiers.dart';
import 'merge_scoring.dart';
import 'merge_state.dart';
import 'merge_tile_source.dart';
import 'tile.dart';

/// What the configuration of Hexa Merge gives (RNF-11, D-132): the board
/// shape (RN-HM-10), the chance of a new 4 (RN-HM-21, D-13), the target
/// tile (RN-HM-50) and the modifiers (RN-HM-100).
final class MergeConfig {
  /// A configuration with the [board] shape, [percentOfFours], the
  /// [target] tile and the [modifiers].
  const MergeConfig({
    required this.board,
    this.percentOfFours = 10,
    this.target = 2048,
    this.modifiers,
  });

  /// The shape of the board (radius 2 on hexagons, RN-HM-10).
  final ShapeSpec board;

  /// The chance of a new tile being a 4, in percent (10 in D-13).
  final int percentOfFours;

  /// The value of the tile that wins the game (2048 by default, RN-HM-50).
  final int target;

  /// The thresholds and chances of the modifiers, or `null` for a game
  /// without them (RN-MOD-03).
  final MergeModifiers? modifiers;
}

/// The family of Hexa Merge (Abstract Factory, D-35, D-100): its rules, its
/// tile source, its scoring and its sessions, for any cell shape (D-25).
///
/// A game is endless and has no timer, but it can undo its last move
/// (RN-HM-80, RN-COM-60): the session carries an undo history of one turn
/// without redo (D-33, ARQ-02 §5). The state already holds the generator,
/// so undoing restores it too (RN-HM-80, 82); nothing is carried over
/// (D-109).
final class HexaMergeFactory<C extends Coord>
    implements VariantFamily<C, Tile, Slide, MergeState<C>> {
  /// The factory for [topology] with its [config].
  ///
  /// Throws an [ArgumentError] if [topology] does not know the board shape,
  /// the board has no room for the two first tiles, the chance of a 4 is
  /// not a percentage, or the target is not a power of two above the tiles
  /// a game starts with, so a bad configuration fails where the factory is
  /// registered.
  HexaMergeFactory(GridTopology<C> topology, MergeConfig config)
    : _emptyBoard = _checkedBoard(Board.of(topology, config.board)),
      _source = RandomTileSource(percentOfFours: config.percentOfFours),
      _target = _checkedTarget(config.target),
      _modifiers = config.modifiers;

  final Board<C, Tile> _emptyBoard;
  final IPieceSource<Tile> _source;
  final int _target;

  final MergeModifiers? _modifiers;

  /// [target] if it is a tile value (RN-HM-01) above 4, the largest tile a
  /// game can start with (RN-HM-11, 21): otherwise a game could start won
  /// and never announce it.
  static int _checkedTarget(int target) {
    if (target <= 4 || target & (target - 1) != 0) {
      throw ArgumentError.value(target, 'target', 'must be a power of 2, > 4');
    }
    return target;
  }

  /// [board] if it has room for the tiles a game starts with (RN-HM-11).
  static Board<C, Tile> _checkedBoard<C extends Coord>(Board<C, Tile> board) {
    if (board.cells.length < initialTiles) {
      throw ArgumentError.value(
        board.cells.length,
        'board',
        'needs at least $initialTiles cells',
      );
    }
    return board;
  }

  /// The scoring of RN-HM-60, 61. Another policy is one line here
  /// (ARQ-02 §10).
  IScoringPolicy<MergeState<C>, MergeEvent<C>> _createScoring() =>
      MergeScoring<C>(flowerMultiplier: _modifiers?.flowerMultiplier ?? 1);

  @override
  HexaMergeRules<C> createRules() => HexaMergeRules<C>(
    _createScoring(),
    _source,
    target: _target,
    modifiers: _modifiers,
  );

  /// An empty board with the two tiles of RN-HM-11, drawn from
  /// `options.seed` with the rule of the new tile (RN-HM-21, RN-COM-41).
  @override
  GameSession<C, Tile, Slide, MergeState<C>> createSession(
    NewGameOptions options,
  ) {
    var state = MergeState(
      board: _emptyBoard,
      random: Xorshift32(options.seed),
      seed: options.seed,
    );
    for (var i = 0; i < initialTiles; i++) {
      // Never null: the constructor checked there is room (RN-HM-11).
      final (spawned, _) = spawnTile(_source, state)!;
      state = spawned;
    }
    return _withUndo(GameEngine(createRules(), state));
  }

  /// The saved game, paused until the player resumes it (D-111,
  /// RN-COM-34), with the undo history it kept (D-107).
  @override
  GameSession<C, Tile, Slide, MergeState<C>> continueSession(
    SavedGame<MergeState<C>> saved,
  ) => _withUndo(
    GameEngine.paused(createRules(), saved.state, inRescue: saved.inRescue),
    from: saved.undo,
  );

  /// A session for [engine] that can undo only the last turn, without
  /// redo (RN-HM-80, 81).
  GameSession<C, Tile, Slide, MergeState<C>> _withUndo(
    GameEngine<C, Tile, Slide, MergeState<C>> engine, {
    UndoSnapshot<MergeState<C>>? from,
  }) => GameSession(
    engine,
    undo: UndoHistory(engine, limit: undoLimit, from: from),
  );

  /// How many turns can be undone in a row (RN-HM-80).
  static const int undoLimit = 1;

  /// How many tiles a game starts with (RN-HM-11).
  static const int initialTiles = 2;
}
