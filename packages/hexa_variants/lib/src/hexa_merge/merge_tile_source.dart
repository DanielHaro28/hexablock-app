import 'package:hexa_engine/hexa_engine.dart';

import 'merge_state.dart';
import 'tile.dart';

/// The value of a new Hexa Merge tile (RN-HM-21, D-13, D-97): a 4 when
/// `next() mod 100 < percentOfFours`, otherwise a 2.
///
/// Like every source, it only gives the value; the cell is drawn first by
/// [spawnTile] from the same generator (RN-HM-21).
final class RandomTileSource implements IPieceSource<Tile> {
  /// A source that gives a 4 with [percentOfFours] % chance (10 in D-13).
  ///
  /// Throws an [ArgumentError] if [percentOfFours] is not between 0 and
  /// 100.
  RandomTileSource({required this.percentOfFours}) {
    if (percentOfFours < 0 || percentOfFours > 100) {
      throw ArgumentError.value(
        percentOfFours,
        'percentOfFours',
        'must be from 0 to 100',
      );
    }
  }

  /// The chance of a 4, in percent.
  final int percentOfFours;

  @override
  (Tile piece, Xorshift32 after) next(Xorshift32 random) {
    final (four, after) = random.chance(percentOfFours);
    return (Tile(four ? 4 : 2), after);
  }
}

/// [state] with a new tile on one of its empty cells, and the event that
/// announces it (RN-HM-20, 21); or `null` if no cell is empty.
///
/// One sequence of the game's generator (RN-COM-42): first the cell,
/// `next() mod (empty cells)` counting them in reading order, then the
/// value from [source]. A stone is not an empty cell; the flower is, and
/// the new tile sits on it without using it (RN-HM-101, 103). The state keeps the generator after both draws, so
/// undoing the turn brings it back (RN-HM-80, 82).
(MergeState<C>, TileSpawned<C>)? spawnTile<C extends Coord>(
  IPieceSource<Tile> source,
  MergeState<C> state,
) {
  final empty = [
    for (final cell in state.board.emptyCells)
      if (!state.stones.contains(cell)) cell,
  ];
  if (empty.isEmpty) return null;
  final (index, afterCell) = state.random.nextInt(empty.length);
  final (tile, after) = source.next(afterCell);
  final cell = empty[index];
  return (
    state.copyWith(board: state.board.withCells({cell: tile}), random: after),
    TileSpawned(cell, tile),
  );
}
