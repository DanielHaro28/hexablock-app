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
///
/// The modifiers are part of the state (RN-MOD-04), so they are saved and
/// undone with it: the [stones], cells with no tile that split the lines
/// (RN-HM-101); the tiles [asleep], with the valid slides each still
/// sleeps (RN-HM-102); and the [flower] (RN-HM-103). [reachedTile] is the
/// largest tile the game ever had, so a threshold reached stays reached
/// even if a power breaks that tile (RN-HM-100).
///
/// [powersUsed] counts the powers of the game (RN-POD-16): it travels in
/// the saved game and undoing does not give a use back (RN-POD-12).
/// [newTileDue] is only true inside a turn, between the slide and its new
/// tile (D-279): a power never brings a new tile (RN-HM-90), and the step
/// that adds it does not get the move. Every state between turns has it
/// false, so it is not saved.
final class MergeState<C extends Coord>
    implements GameState<C, Tile>, IRandomSeeded {
  /// A state with [board], the generator [random], the [seed] the game
  /// started with, [score] and whether the target tile was
  /// [targetAlreadyReached].
  ///
  /// [targetAlreadyReached], with its modifiers: the [stones], the tiles
  /// [asleep] and the [flower].
  ///
  /// Throws an [ArgumentError] if [score] or [powersUsed] is negative
  /// (RN-COM-50), a modifier is not on the board, a stone holds a tile or
  /// the flower, a tile asleep is not a tile or sleeps for no slide.
  MergeState({
    required this.board,
    required this.random,
    required this.seed,
    this.score = 0,
    this.targetAlreadyReached = false,
    int reachedTile = 0,
    Set<C> stones = const {},
    Map<C, int> asleep = const {},
    this.flower,
    this.powersUsed = 0,
    this.newTileDue = false,
  }) : reachedTile = _max(reachedTile, _highestOf(board)),
       stones = Set.unmodifiable(stones),
       asleep = Map.unmodifiable(asleep) {
    if (score < 0) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
    if (powersUsed < 0) {
      throw ArgumentError.value(powersUsed, 'powersUsed', 'must not be < 0');
    }
    for (final stone in stones) {
      if (!board.contains(stone) || board.cell(stone) != null) {
        throw ArgumentError.value(stone, 'stones', 'must be an empty cell');
      }
    }
    for (final MapEntry(key: cell, value: slides) in asleep.entries) {
      if (board.cell(cell) == null || slides <= 0) {
        throw ArgumentError.value(cell, 'asleep', 'must be a tile, > 0');
      }
    }
    if (flower case final flower?
        when !board.contains(flower) || stones.contains(flower)) {
      throw ArgumentError.value(flower, 'flower', 'must be a free cell');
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

  /// The stones: cells with no tile that no tile enters or crosses, and
  /// that split each line into stretches (RN-HM-101).
  final Set<C> stones;

  /// The tiles asleep, with the valid slides each still sleeps: they act
  /// as stones until they wake up (RN-HM-102).
  final Map<C, int> asleep;

  /// The cell of the flower, if there is one (RN-HM-103).
  final C? flower;

  /// How many powers the game used (RN-POD-10, 16).
  final int powersUsed;

  /// Whether the turn slid and its new tile is still to come (D-279).
  final bool newTileDue;

  /// The cells that do not move in a slide: the stones and the tiles
  /// asleep (RN-HM-101, 102).
  Set<C> get fixedCells => {...stones, ...asleep.keys};

  /// The value of the largest tile on the board, or 0 if it has none.
  int get highestTile => _highestOf(board);

  /// The value of the largest tile the game ever had: never less than
  /// [highestTile] (RN-HM-100).
  final int reachedTile;

  static int _highestOf<C extends Coord>(Board<C, Tile> board) => board
      .contents
      .values
      .fold(0, (highest, tile) => tile.value > highest ? tile.value : highest);

  static int _max(int a, int b) => a > b ? a : b;

  /// This state with the given changes; [withoutFlower] takes the flower
  /// away.
  MergeState<C> copyWith({
    Board<C, Tile>? board,
    Xorshift32? random,
    int? score,
    bool? targetAlreadyReached,
    Set<C>? stones,
    Map<C, int>? asleep,
    C? flower,
    bool withoutFlower = false,
    int? powersUsed,
    bool? newTileDue,
  }) => MergeState(
    board: board ?? this.board,
    random: random ?? this.random,
    seed: seed,
    score: score ?? this.score,
    targetAlreadyReached: targetAlreadyReached ?? this.targetAlreadyReached,
    reachedTile: reachedTile,
    stones: stones ?? this.stones,
    asleep: asleep ?? this.asleep,
    flower: withoutFlower ? null : flower ?? this.flower,
    powersUsed: powersUsed ?? this.powersUsed,
    newTileDue: newTileDue ?? this.newTileDue,
  );

  @override
  bool operator ==(Object other) =>
      other is MergeState<C> &&
      other.board == board &&
      other.random == random &&
      other.seed == seed &&
      other.score == score &&
      other.targetAlreadyReached == targetAlreadyReached &&
      other.reachedTile == reachedTile &&
      other.stones.length == stones.length &&
      other.stones.containsAll(stones) &&
      other.asleep.length == asleep.length &&
      asleep.entries.every((entry) => other.asleep[entry.key] == entry.value) &&
      other.flower == flower &&
      other.powersUsed == powersUsed &&
      other.newTileDue == newTileDue;

  @override
  int get hashCode => Object.hash(
    board,
    random,
    seed,
    score,
    targetAlreadyReached,
    reachedTile,
    Object.hashAllUnordered(stones),
    Object.hashAllUnordered(
      asleep.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    flower,
    powersUsed,
    newTileDue,
  );

  @override
  String toString() =>
      'MergeState(score: $score, seed: $seed, '
      'targetAlreadyReached: $targetAlreadyReached, '
      'reachedTile: $reachedTile, stones: $stones, '
      'asleep: $asleep, flower: $flower, powersUsed: $powersUsed, '
      'newTileDue: $newTileDue, $board)';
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

/// A stone appeared on the empty [cell] (RN-HM-101, RN-MOD-04).
final class StonePlaced<C extends Coord> extends MergeEvent<C> {
  /// A stone on [cell].
  const StonePlaced(this.cell);

  /// Where the stone is.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is StonePlaced<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(StonePlaced, cell);

  @override
  String toString() => 'StonePlaced($cell)';
}

/// The new tile on [cell] was born asleep for [slides] valid slides
/// (RN-HM-102, RN-MOD-04).
final class TileFellAsleep<C extends Coord> extends MergeEvent<C> {
  /// The tile on [cell] sleeps for [slides] slides.
  const TileFellAsleep(this.cell, this.slides);

  /// Where the tile is.
  final C cell;

  /// How many valid slides it sleeps.
  final int slides;

  @override
  bool operator ==(Object other) =>
      other is TileFellAsleep<C> &&
      other.cell == cell &&
      other.slides == slides;

  @override
  int get hashCode => Object.hash(TileFellAsleep, cell, slides);

  @override
  String toString() => 'TileFellAsleep($cell, $slides)';
}

/// The tile on [cell] woke up: it slides and merges again (RN-HM-102,
/// RN-MOD-04).
final class TileWokeUp<C extends Coord> extends MergeEvent<C> {
  /// The tile on [cell] woke up.
  const TileWokeUp(this.cell);

  /// Where the tile is.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is TileWokeUp<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(TileWokeUp, cell);

  @override
  String toString() => 'TileWokeUp($cell)';
}

/// The flower appeared on [cell] (RN-HM-103, RN-MOD-04).
final class FlowerPlaced<C extends Coord> extends MergeEvent<C> {
  /// The flower on [cell].
  const FlowerPlaced(this.cell);

  /// Where the flower is.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is FlowerPlaced<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(FlowerPlaced, cell);

  @override
  String toString() => 'FlowerPlaced($cell)';
}

/// A merge on [cell] used the flower, which scored its points again and
/// went away (RN-HM-103, RN-MOD-04).
final class FlowerUsed<C extends Coord> extends MergeEvent<C> {
  /// The flower on [cell] was used.
  const FlowerUsed(this.cell);

  /// Where the flower was.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is FlowerUsed<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(FlowerUsed, cell);

  @override
  String toString() => 'FlowerUsed($cell)';
}

/// The Hammer emptied [cell]: its tile or its stone went away (RN-HM-91).
final class CellHammered<C extends Coord> extends MergeEvent<C> {
  /// The Hammer emptied [cell].
  const CellHammered(this.cell);

  /// The cell emptied.
  final C cell;

  @override
  bool operator ==(Object other) =>
      other is CellHammered<C> && other.cell == cell;

  @override
  int get hashCode => Object.hash(CellHammered, cell);

  @override
  String toString() => 'CellHammered($cell)';
}

/// The Swap made the tiles on [first] and [second] change places
/// (RN-HM-92).
final class TilesSwapped<C extends Coord> extends MergeEvent<C> {
  /// The tiles on [first] and [second] changed places.
  const TilesSwapped(this.first, this.second);

  /// The cell of one tile.
  final C first;

  /// The cell of the other tile.
  final C second;

  @override
  bool operator ==(Object other) =>
      other is TilesSwapped<C> &&
      other.first == first &&
      other.second == second;

  @override
  int get hashCode => Object.hash(TilesSwapped, first, second);

  @override
  String toString() => 'TilesSwapped($first, $second)';
}

/// The Broom took away the tiles of value 2 on [cells], in reading order
/// (RN-HM-93).
final class TilesSwept<C extends Coord> extends MergeEvent<C> {
  /// The tiles on [cells] went away.
  TilesSwept(Iterable<C> cells) : cells = List.unmodifiable(cells);

  /// The cells emptied.
  final List<C> cells;

  @override
  bool operator ==(Object other) {
    if (other is! TilesSwept<C> || other.cells.length != cells.length) {
      return false;
    }
    for (var i = 0; i < cells.length; i++) {
      if (other.cells[i] != cells[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(TilesSwept, Object.hashAll(cells));

  @override
  String toString() => 'TilesSwept($cells)';
}
