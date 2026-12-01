import 'package:hexa_engine/hexa_engine.dart';

import 'hexa_merge_rules.dart';
import 'merge_scoring.dart';
import 'merge_state.dart';
import 'merge_tile_source.dart';
import 'tile.dart';

/// What the configuration of Hexa Merge gives (RNF-11, D-132): the board
/// shape (RN-HM-10) and the chance of a new 4 (RN-HM-21, D-13).
final class MergeConfig {
  /// A configuration with the [board] shape and [percentOfFours].
  const MergeConfig({required this.board, this.percentOfFours = 10});

  /// The shape of the board (radius 2 on hexagons, RN-HM-10).
  final ShapeSpec board;

  /// The chance of a new tile being a 4, in percent (10 in D-13).
  final int percentOfFours;
}

/// The family of Hexa Merge (Abstract Factory, D-35, D-100): its rules, its
/// tile source, its scoring and its sessions, for any cell shape (D-25).
final class HexaMergeFactory<C extends Coord>
    implements VariantFamily<C, Tile, Slide, MergeState<C>> {
  /// The factory for [topology] with its [config].
  ///
  /// Throws an [ArgumentError] if [topology] does not know the board shape,
  /// the board has no room for the two first tiles or the chance of a 4 is
  /// not a percentage, so a bad configuration fails where the factory is
  /// registered.
  HexaMergeFactory(GridTopology<C> topology, MergeConfig config)
    : _emptyBoard = _checkedBoard(Board.of(topology, config.board)),
      _source = RandomTileSource(percentOfFours: config.percentOfFours);

  final Board<C, Tile> _emptyBoard;
  final IPieceSource<Tile> _source;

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
      MergeScoring<C>();

  @override
  HexaMergeRules<C> createRules() =>
      HexaMergeRules<C>(_createScoring(), _source);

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
    return GameSession(GameEngine(createRules(), state));
  }

  /// The saved game, paused until the player resumes it (D-111,
  /// RN-COM-34).
  @override
  GameSession<C, Tile, Slide, MergeState<C>> continueSession(
    SavedGame<MergeState<C>> saved,
  ) => GameSession(GameEngine.paused(createRules(), saved.state));

  /// How many tiles a game starts with (RN-HM-11).
  static const int initialTiles = 2;
}
