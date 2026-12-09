import 'package:hexa_engine/hexa_engine.dart';

import 'tile.dart';

/// The state of a Hexa Merge game (ARQ-02 §4.2): immutable, so a turn
/// returns a new one.
///
/// The generator is part of the state (RN-COM-42), so undoing a turn
/// brings it back with the board and the score (RN-HM-80), and [seed] is
/// the one the game started with (RN-COM-45). [targetAlreadyReached] says
/// whether the target tile was already on the board when the last turn
/// started, so its victory was announced at the end of an earlier turn and
/// is not announced again (RN-HM-51). Right after the winning turn it is
/// still false. Undoing the winning move brings back the state before it,
/// so playing it again announces the victory again (D-115).
final class MergeState<C extends Coord>
    implements GameState<C, Tile>, IRandomSeeded {
  /// A state with [board], the generator [random], the [seed] the game
  /// started with, [score] and whether the target tile was
  /// [targetAlreadyReached].
  ///
  /// Throws an [ArgumentError] if [score] is negative (RN-COM-50).
  MergeState({
    required this.board,
    required this.random,
    required this.seed,
    this.score = 0,
    this.targetAlreadyReached = false,
  }) {
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
  }

  @override
  final Board<C, Tile> board;

  /// The game's generator, after the last draw.
  final Xorshift32 random;

  @override
  final int seed;

  @override
  final int score;

  /// Whether the target tile was already on the board when the last turn
  /// started: its victory was announced at the end of an earlier turn
  /// (RN-HM-51).
  final bool targetAlreadyReached;

  /// The value of the largest tile on the board, or 0 if it has none.
  int get highestTile => board.contents.values.fold(
    0,
    (highest, tile) => tile.value > highest ? tile.value : highest,
  );

  /// This state with the given changes.
  MergeState<C> copyWith({
    Board<C, Tile>? board,
    Xorshift32? random,
    int? score,
    bool? targetAlreadyReached,
  }) => MergeState(
    board: board ?? this.board,
    random: random ?? this.random,
    seed: seed,
    score: score ?? this.score,
    targetAlreadyReached: targetAlreadyReached ?? this.targetAlreadyReached,
  );

  @override
  bool operator ==(Object other) =>
      other is MergeState<C> &&
      other.board == board &&
      other.random == random &&
      other.seed == seed &&
      other.score == score &&
      other.targetAlreadyReached == targetAlreadyReached;

  @override
  int get hashCode =>
      Object.hash(board, random, seed, score, targetAlreadyReached);

  @override
  String toString() =>
      'MergeState(score: $score, seed: $seed, '
      'targetAlreadyReached: $targetAlreadyReached, $board)';
}

/// The only Hexa Merge move: slide every tile towards [direction], one of
/// the directions of the board's topology (RN-HM-30).
final class Slide {
  /// A slide towards [direction].
  const Slide(this.direction);

  /// Where the tiles go.
  final Direction direction;

  @override
  bool operator ==(Object other) =>
      other is Slide && other.direction == direction;

  @override
  int get hashCode => direction.hashCode;

  @override
  String toString() => 'Slide(${direction.id})';
}

/// What a Hexa Merge turn did, for the screen, the sound and the score, in
/// the order of RN-HM §11 (RN-COM-25).
sealed class MergeEvent<C extends Coord> extends GameEvent<C> {
  const MergeEvent();
}

/// The tiles slid towards [direction] (RN-HM-40, 41): each tile that moved
/// went from a key of [moves] to its value. A tile that merged moved to the
/// cell of the merge; a tile that stayed is not in [moves].
final class TilesSlid<C extends Coord> extends MergeEvent<C> {
  /// The tiles slid towards [direction], moving as [moves] says.
  TilesSlid(this.direction, Map<C, C> moves) : moves = Map.unmodifiable(moves);

  /// Where the tiles went.
  final Direction direction;

  /// From where to where each tile that moved went.
  final Map<C, C> moves;

  @override
  bool operator ==(Object other) =>
      other is TilesSlid<C> &&
      other.direction == direction &&
      other.moves.length == moves.length &&
      moves.entries.every((move) => other.moves[move.key] == move.value);

  @override
  int get hashCode => Object.hash(
    direction,
    Object.hashAllUnordered(
      moves.entries.map((move) => Object.hash(move.key, move.value)),
    ),
  );

  @override
  String toString() => 'TilesSlid(${direction.id}, $moves)';
}

/// Two equal tiles fused into [tile] on [cell] (RN-HM-41, 42).
final class TilesMerged<C extends Coord> extends MergeEvent<C> {
  /// Two tiles fused into [tile] on [cell].
  const TilesMerged(this.cell, this.tile);

  /// Where the produced tile is.
  final C cell;

  /// The produced tile, of double value.
  final Tile tile;

  @override
  bool operator ==(Object other) =>
      other is TilesMerged<C> && other.cell == cell && other.tile == tile;

  @override
  int get hashCode => Object.hash(cell, tile);

  @override
  String toString() => 'TilesMerged($cell, ${tile.value})';
}

/// A new [tile] appeared on the empty [cell] after a valid slide
/// (RN-HM-20, 21). It scores nothing (RN-HM-61). The two tiles a game
/// starts with (RN-HM-11) come with the state, not as events.
final class TileSpawned<C extends Coord> extends MergeEvent<C> {
  /// The new [tile] appeared on [cell].
  const TileSpawned(this.cell, this.tile);

  /// Where the new tile is.
  final C cell;

  /// The new tile: a 2 or a 4.
  final Tile tile;

  @override
  bool operator ==(Object other) =>
      other is TileSpawned<C> && other.cell == cell && other.tile == tile;

  @override
  int get hashCode => Object.hash(TileSpawned, cell, tile);

  @override
  String toString() => 'TileSpawned($cell, ${tile.value})';
}
