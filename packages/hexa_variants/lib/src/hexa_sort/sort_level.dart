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
    required Map<C, int> wasps,
    required Set<C> honeyCells,
    required Map<C, int> covered,
  }) : palette = List.unmodifiable(palette),
       wasps = Map.unmodifiable(wasps),
       honeyCells = Set.unmodifiable(honeyCells),
       covered = Map.unmodifiable(covered);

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

  /// Initial goals left for each wasp (RN-HS-102).
  final Map<C, int> wasps;

  /// Cells where a goal earns the honey-cell bonus (RN-HS-103).
  final Set<C> honeyCells;

  /// Initial goals left for each covered comb (RN-HS-104).
  final Map<C, int> covered;

  @override
  bool operator ==(Object other) =>
      other is SortLevel<C> &&
      other.id == id &&
      other.goals == goals &&
      other.seed == seed &&
      other.generation == generation &&
      other.board == board &&
      _samePalette(other.palette) &&
      sameSortCountdowns(wasps, other.wasps) &&
      sameSortCountdowns(covered, other.covered) &&
      honeyCells.length == other.honeyCells.length &&
      honeyCells.containsAll(other.honeyCells);

  bool _samePalette(List<TileColor> others) {
    if (others.length != palette.length) return false;
    for (var i = 0; i < palette.length; i++) {
      if (others[i] != palette[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    id,
    goals,
    Object.hashAll(palette),
    seed,
    generation,
    board,
    sortCountdownHash(wasps),
    sortCountdownHash(covered),
    Object.hashAllUnordered(honeyCells),
  );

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

  /// The board has no cell.
  board,

  /// An initial stack is outside the board.
  stackOutsideBoard,

  /// Two initial stacks on the same cell.
  repeatedStackCell,

  /// An initial stack uses a color outside the palette.
  stackColor,

  /// An initial stack has a top block of 10 or more tiles.
  stackTopBlock,

  /// An RN-HS-13 modifier is repeated, out of bounds or on the wrong cell.
  modifier,

  /// The initial stacks and covered combs leave no empty cell.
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

  /// Bounds of the countdown declared by a level (RN-HS-13).
  static const minModifierGoals = 1, maxModifierGoals = 3;

  final GridTopology<C> _topology;
  String? _id;
  int? _goals;
  List<TileColor>? _palette;
  int? _seed;
  SortGeneration? _generation;
  List<C>? _boardCells;
  final List<(C, ColorStack)> _stacks = [];
  final List<(C, int)> _wasps = [];
  final List<C> _honeyCells = [];
  final List<(C, int)> _covered = [];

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
  /// (RN-TOP-11) from the app's configuration.
  ///
  /// Throws an [ArgumentError] right away if the topology does not know
  /// [spec]: the shape comes from the configuration, not from the level, so
  /// that is a programming error and not an invalid level.
  SortLevelBuilder<C> withBoardShape(ShapeSpec spec) {
    _boardCells = List.of(_topology.cellsOf(spec));
    return this;
  }

  /// The board has exactly [cells]: the `board` of the level.
  SortLevelBuilder<C> withBoardCells(Iterable<C> cells) {
    _boardCells = List.of(cells);
    return this;
  }

  /// The level starts with [stack] on [cell].
  SortLevelBuilder<C> withInitialStack(C cell, ColorStack stack) {
    _stacks.add((cell, stack));
    return this;
  }

  /// A wasp on an initial stack leaves after [goals] neighboring goals.
  SortLevelBuilder<C> withWasp(C cell, int goals) {
    _wasps.add((cell, goals));
    return this;
  }

  /// A cell where goals earn the honey-cell bonus.
  SortLevelBuilder<C> withHoneyCell(C cell) {
    _honeyCells.add(cell);
    return this;
  }

  /// A covered comb opens after [goals] neighboring goals.
  SortLevelBuilder<C> withCoveredComb(C cell, int goals) {
    _covered.add((cell, goals));
    return this;
  }

  /// The level, once every step was given and RN-HS-12 and RN-HS-13 hold.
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
    _check(id, cells.isNotEmpty, SortLevelProblem.board);
    final empty = Board<C, ColorStack>(_topology, cells);
    final stacks = _initialStacks(id, empty, palette);
    final board = empty.withCells(stacks);
    final modifiedCells = <C>{};
    void checkCell(C cell, {required bool needsStack}) {
      _check(
        id,
        board.contains(cell) &&
            stacks.containsKey(cell) == needsStack &&
            modifiedCells.add(cell),
        SortLevelProblem.modifier,
      );
    }

    Map<C, int> countdowns(List<(C, int)> entries, {required bool needsStack}) {
      final result = <C, int>{};
      for (final (cell, goals) in entries) {
        checkCell(cell, needsStack: needsStack);
        _check(
          id,
          goals >= minModifierGoals && goals <= maxModifierGoals,
          SortLevelProblem.modifier,
        );
        result[cell] = goals;
      }
      return result;
    }

    final wasps = countdowns(_wasps, needsStack: true);
    final covered = countdowns(_covered, needsStack: false);
    for (final cell in _honeyCells) {
      checkCell(cell, needsStack: false);
    }
    _check(
      id,
      stacks.length + covered.length < board.cells.length,
      SortLevelProblem.noEmptyCell,
    );
    return SortLevel._(
      id: id,
      goals: goals,
      palette: palette,
      seed: seed,
      generation: generation,
      board: board,
      wasps: wasps,
      covered: covered,
      honeyCells: _honeyCells.toSet(),
    );
  }

  static bool _coherent(SortGeneration generation) =>
      generation.minHeight >= 1 &&
      generation.minHeight <= generation.maxHeight &&
      generation.maxHeight < ColorStack.goalBlockSize &&
      generation.maxBlocks >= 1;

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
        stack.topBlockSize < ColorStack.goalBlockSize,
        SortLevelProblem.stackTopBlock,
      );
      stacks[cell] = stack;
    }
    return stacks;
  }

  static void _check(String id, bool holds, SortLevelProblem problem) {
    if (!holds) throw InvalidSortLevel(id, problem);
  }
}

// Countdown maps are compared by value, independently of insertion order.
bool sameSortCountdowns<C extends Coord>(Map<C, int> a, Map<C, int> b) =>
    a.length == b.length &&
    a.entries.every((entry) => b[entry.key] == entry.value);

int sortCountdownHash<C extends Coord>(Map<C, int> map) =>
    Object.hashAllUnordered(
      map.entries.map((entry) => Object.hash(entry.key, entry.value)),
    );
