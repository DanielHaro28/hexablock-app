import 'package:hexa_engine/hexa_engine.dart';

import 'color_stack.dart';

/// The parameters of the random stacks of a level (RN-HS-21): the heights
/// go from [minHeight] to [maxHeight] and a stack has up to [maxBlocks]
/// blocks.
///
/// Plain data: [SortLevelBuilder] checks that they make sense (RN-HS-12).
final class SortGeneration {
  /// Stacks of [minHeight] to [maxHeight] tiles in up to [maxBlocks] blocks.
  const SortGeneration({
    required this.minHeight,
    required this.maxHeight,
    required this.maxBlocks,
  });

  /// The lowest height of a stack (`altMin`).
  final int minHeight;

  /// The highest height of a stack (`altMax`).
  final int maxHeight;

  /// The most blocks a stack has (`bloquesMax`).
  final int maxBlocks;

  @override
  bool operator ==(Object other) =>
      other is SortGeneration &&
      other.minHeight == minHeight &&
      other.maxHeight == maxHeight &&
      other.maxBlocks == maxBlocks;

  @override
  int get hashCode => Object.hash(minHeight, maxHeight, maxBlocks);

  @override
  String toString() =>
      'SortGeneration($minHeight-$maxHeight, blocks: $maxBlocks)';
}

/// A valid Hexa Sort level (RN-HS-11): its goals, its palette, the seed and
/// the parameters of its random stacks, and its board with the initial
/// stacks already in place.
///
/// Only [SortLevelBuilder] makes one, so a level that exists passed
/// RN-HS-12. Immutable and compared by value, so the state that keeps it
/// still compares by value (D-165).
final class SortLevel<C extends Coord> {
  SortLevel._({
    required this.id,
    required this.goals,
    required List<TileColor> palette,
    required this.seed,
    required this.generation,
    required this.board,
  }) : palette = List.unmodifiable(palette);

  /// The `id` of the level contract (D-47), such as `sort-any-001`.
  final String id;

  /// How many goals win the level (RN-HS-52).
  final int goals;

  /// The colors of the level, 3 to 6 and all different.
  final List<TileColor> palette;

  /// The seed of the level's generator (RN-HS-21, RN-COM-43).
  final int seed;

  /// The parameters of the random stacks.
  final SortGeneration generation;

  /// The board of the level with its initial stacks (RN-HS-10, 11).
  final Board<C, ColorStack> board;

  @override
  bool operator ==(Object other) =>
      other is SortLevel<C> &&
      other.id == id &&
      other.goals == goals &&
      other.seed == seed &&
      other.generation == generation &&
      other.board == board &&
      _samePalette(other.palette);

  bool _samePalette(List<TileColor> others) {
    if (others.length != palette.length) return false;
    for (var i = 0; i < palette.length; i++) {
      if (others[i] != palette[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(id, goals, Object.hashAll(palette), seed, generation, board);

  @override
  String toString() => 'SortLevel($id, goals: $goals, palette: $palette)';
}

/// Why a Hexa Sort level was rejected (RN-HS-12).
enum SortLevelProblem {
  /// The id, the goals, the palette, the seed, the generation or the board
  /// was never given.
  incomplete,

  /// Fewer than one goal.
  goals,

  /// Not 3 to 6 colors, or a color repeated.
  palette,

  /// The seed does not fit in 32 bits (RN-COM-43).
  seed,

  /// The heights or the blocks do not make sense: from 1 to 9 tiles, the
  /// lowest not above the highest, and at least one block. Below 10, so a
  /// new stack never meets a goal by itself (RN-HS-22).
  generation,

  /// The topology does not know the board, or it has no cell.
  board,

  /// An initial stack is outside the board.
  stackOutsideBoard,

  /// Two initial stacks on the same cell.
  repeatedStackCell,

  /// An initial stack uses a color outside the palette.
  stackColor,

  /// An initial stack has a top block of 10 or more tiles.
  stackTopBlock,

  /// The initial stacks leave no empty cell.
  noEmptyCell,
}

/// A Hexa Sort level that breaks RN-HS-12, and the [problem] it has.
///
/// An exception, not an error: a level comes from outside the app (bundled
/// or downloaded, RN-COM-71, SEC-MOB-06), so it can be wrong without a
/// programming mistake.
final class InvalidSortLevel implements Exception {
  /// The level [levelId] (if it had one) is rejected because of [problem].
  const InvalidSortLevel(this.levelId, this.problem);

  /// The id the level declared, if any.
  final String? levelId;

  /// Which validation failed.
  final SortLevelProblem problem;

  @override
  String toString() => 'InvalidSortLevel($levelId, ${problem.name})';
}

/// Builds a Hexa Sort level step by step and validates it at the end
/// (Builder, ARQ-02 §11, RN-HS-12).
///
/// The JSON mapper of the app is the director; a level validator can use
/// the same builder. Every step returns this builder, so the steps chain.
final class SortLevelBuilder<C extends Coord> {
  /// A builder of levels on [topology].
  SortLevelBuilder(this._topology);

  /// The fewest and the most colors of a palette (RN-HS-12).
  static const minPalette = 3, maxPalette = 6;

  /// The size of a top block that meets a goal (RN-HS-50): no initial stack
  /// may have one (RN-HS-12), and no stack may be generated that tall
  /// (RN-HS-22).
  static const goalBlock = 10;

  final GridTopology<C> _topology;
  String? _id;
  int? _goals;
  List<TileColor>? _palette;
  int? _seed;
  SortGeneration? _generation;
  Iterable<C> Function()? _boardCells;
  final List<(C, ColorStack)> _stacks = [];

  /// The level is [id].
  SortLevelBuilder<C> withId(String id) {
    _id = id;
    return this;
  }

  /// The level is won with [goals] goals.
  SortLevelBuilder<C> withGoals(int goals) {
    _goals = goals;
    return this;
  }

  /// The level uses the colors of [palette], in that order.
  SortLevelBuilder<C> withPalette(List<TileColor> palette) {
    _palette = List.of(palette);
    return this;
  }

  /// The level's generator starts from [seed].
  SortLevelBuilder<C> withSeed(int seed) {
    _seed = seed;
    return this;
  }

  /// The random stacks follow [generation].
  SortLevelBuilder<C> withGeneration(SortGeneration generation) {
    _generation = generation;
    return this;
  }

  /// The board has the shape [spec]: the default of the topology
  /// (RN-TOP-11) or one from configuration.
  SortLevelBuilder<C> withBoardShape(ShapeSpec spec) {
    _boardCells = () => _topology.cellsOf(spec);
    return this;
  }

  /// The board has exactly [cells]: the `board` of the level.
  SortLevelBuilder<C> withBoardCells(Iterable<C> cells) {
    final copy = List.of(cells);
    _boardCells = () => copy;
    return this;
  }

  /// The level starts with [stack] on [cell].
  SortLevelBuilder<C> withInitialStack(C cell, ColorStack stack) {
    _stacks.add((cell, stack));
    return this;
  }

  /// The level, once every step was given and RN-HS-12 holds.
  ///
  /// Throws an [InvalidSortLevel] with the first problem found.
  SortLevel<C> build() {
    final (id, goals, palette, seed, generation, cells) = (
      _id,
      _goals,
      _palette,
      _seed,
      _generation,
      _boardCells,
    );
    if (id == null ||
        goals == null ||
        palette == null ||
        seed == null ||
        generation == null ||
        cells == null) {
      throw InvalidSortLevel(id, SortLevelProblem.incomplete);
    }
    _check(id, goals >= 1, SortLevelProblem.goals);
    _check(
      id,
      palette.length >= minPalette &&
          palette.length <= maxPalette &&
          palette.toSet().length == palette.length,
      SortLevelProblem.palette,
    );
    _check(id, seed >= 0 && seed <= Xorshift32.maxSeed, SortLevelProblem.seed);
    _check(id, _coherent(generation), SortLevelProblem.generation);
    final board = _board(id, cells);
    return SortLevel._(
      id: id,
      goals: goals,
      palette: palette,
      seed: seed,
      generation: generation,
      board: board.withCells(_initialStacks(id, board, palette)),
    );
  }

  static bool _coherent(SortGeneration generation) =>
      generation.minHeight >= 1 &&
      generation.minHeight <= generation.maxHeight &&
      generation.maxHeight < goalBlock &&
      generation.maxBlocks >= 1;

  Board<C, ColorStack> _board(String id, Iterable<C> Function() cells) {
    try {
      return Board(_topology, cells());
    } on ArgumentError {
      // An unknown shape kind or no cell at all (Board, cellsOf).
      throw InvalidSortLevel(id, SortLevelProblem.board);
    }
  }

  Map<C, ColorStack> _initialStacks(
    String id,
    Board<C, ColorStack> board,
    List<TileColor> palette,
  ) {
    final stacks = <C, ColorStack>{};
    for (final (cell, stack) in _stacks) {
      _check(id, board.contains(cell), SortLevelProblem.stackOutsideBoard);
      _check(id, !stacks.containsKey(cell), SortLevelProblem.repeatedStackCell);
      _check(
        id,
        stack.tiles.every(palette.contains),
        SortLevelProblem.stackColor,
      );
      _check(
        id,
        stack.topBlockSize < goalBlock,
        SortLevelProblem.stackTopBlock,
      );
      stacks[cell] = stack;
    }
    _check(
      id,
      stacks.length < board.cells.length,
      SortLevelProblem.noEmptyCell,
    );
    return stacks;
  }

  static void _check(String id, bool holds, SortLevelProblem problem) {
    if (!holds) throw InvalidSortLevel(id, problem);
  }
}
