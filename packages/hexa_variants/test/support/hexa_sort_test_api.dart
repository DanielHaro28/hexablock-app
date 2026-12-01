import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// Hexa Sort as a test sees it (D-176, ESTRATEGIA-PRUEBAS §5.1): its
/// levels.
///
/// A test only says what happens: `given…` changes one piece of a valid
/// level and returns this API so the calls chain, `when…` builds the level,
/// and `then…` checks whether it was accepted and what it holds. This
/// class drives the [SortLevelBuilder], so a builder that changes is fixed
/// here and in no test (Martin, cap. 28, p. 252).
///
/// The level starts as the default one of [SortLevelMother]: valid, on the
/// radius-2 board of RN-HS-10, without initial stacks.
final class HexaSortTestApi<C extends Coord> {
  HexaSortTestApi._(this._topology, this._board);

  /// Hexa Sort on hexagons, the cell shape of every example of
  /// 02-RN-HEXA-SORT.
  static HexaSortTestApi<HexCoord> onHexagons() =>
      HexaSortTestApi._(SortLevelMother.topology, SortLevelMother.board);

  /// Hexa Sort on a 4 × 4 board with two cell types (like triangles ▲ and
  /// ▼): a level of topology `any` is played on whatever cell shape the
  /// player chose (RN-COM-75, RNF-04, D-25).
  static HexaSortTestApi<FakeCoord> onTwoCellTypes() => HexaSortTestApi._(
    SortLevelMother.twoCellTypes,
    SortLevelMother.twoCellTypesBoard,
  );

  final GridTopology<C> _topology;
  ShapeSpec _board;
  List<C>? _boardCells;
  String? _id = SortLevelMother.id;
  int? _goals = SortLevelMother.goals;
  List<TileColor>? _palette = SortLevelMother.palette;
  int? _seed = SortLevelMother.seed;
  SortGeneration? _generation = SortLevelMother.generation;
  final List<(C, ColorStack)> _stacks = [];

  SortLevel<C>? _level;
  InvalidSortLevel? _rejection;
  ArgumentError? _configurationError;

  /// The level is won with [goals] goals.
  HexaSortTestApi<C> givenTheGoals(int goals) {
    _goals = goals;
    return this;
  }

  /// The level uses the colors of [palette].
  HexaSortTestApi<C> givenThePalette(List<TileColor> palette) {
    _palette = palette;
    return this;
  }

  /// The level's generator starts from [seed].
  HexaSortTestApi<C> givenTheSeed(int seed) {
    _seed = seed;
    return this;
  }

  /// The random stacks have [minHeight] to [maxHeight] tiles in up to
  /// [maxBlocks] blocks.
  /// The ones not given are those of [SortLevelMother.generation].
  HexaSortTestApi<C> givenTheGeneration({
    int? minHeight,
    int? maxHeight,
    int? maxBlocks,
  }) {
    const defaults = SortLevelMother.generation;
    _generation = SortGeneration(
      minHeight: minHeight ?? defaults.minHeight,
      maxHeight: maxHeight ?? defaults.maxHeight,
      maxBlocks: maxBlocks ?? defaults.maxBlocks,
    );
    return this;
  }

  /// The board has the shape [spec] instead of the default one.
  HexaSortTestApi<C> givenTheBoardShape(ShapeSpec spec) {
    _board = spec;
    return this;
  }

  /// The board has exactly [cells]: the `board` of a level.
  HexaSortTestApi<C> givenTheBoardCells(Iterable<C> cells) {
    _boardCells = List.of(cells);
    return this;
  }

  /// The level starts with [stack] on [cell].
  HexaSortTestApi<C> givenAnInitialStack(C cell, ColorStack stack) {
    _stacks.add((cell, stack));
    return this;
  }

  /// The level starts with a stack of [stack] on every cell of the board
  /// but [empty].
  HexaSortTestApi<C> givenInitialStacksEverywhereBut(
    Set<C> empty,
    ColorStack stack,
  ) {
    for (final cell in _boardCells ?? _topology.cellsOf(_board)) {
      if (!empty.contains(cell)) _stacks.add((cell, stack));
    }
    return this;
  }

  /// The level never says how many goals it has.
  HexaSortTestApi<C> givenNoGoals() {
    _goals = null;
    return this;
  }

  /// The level has no id.
  HexaSortTestApi<C> givenNoId() {
    _id = null;
    return this;
  }

  /// The level is built from what was given (RN-HS-11, 12).
  void whenTheLevelIsBuilt() {
    try {
      _level = _build();
    } on InvalidSortLevel catch (rejection) {
      _rejection = rejection;
    } on ArgumentError catch (error) {
      _configurationError = error;
    }
  }

  SortLevel<C> _build() {
    final builder = SortLevelBuilder(_topology);
    if (_id case final id?) builder.withId(id);
    if (_goals case final goals?) builder.withGoals(goals);
    if (_palette case final palette?) builder.withPalette(palette);
    if (_seed case final seed?) builder.withSeed(seed);
    if (_generation case final generation?) builder.withGeneration(generation);
    if (_boardCells case final cells?) {
      builder.withBoardCells(cells);
    } else {
      builder.withBoardShape(_board);
    }
    for (final (cell, stack) in _stacks) {
      builder.withInitialStack(cell, stack);
    }
    return builder.build();
  }

  /// The level was accepted.
  void thenTheLevelIsAccepted() {
    expect(_rejection, isNull, reason: 'the level was rejected');
    expect(_level, isNotNull);
  }

  /// The configuration was rejected: the topology does not know the board
  /// shape, a programming error and not an invalid level.
  void thenTheConfigurationIsRejected() {
    expect(_level, isNull, reason: 'the level was accepted');
    expect(_configurationError, isArgumentError);
  }

  /// The level was rejected because of [problem] (RN-HS-12).
  void thenTheLevelIsRejectedBecause(SortLevelProblem problem) {
    expect(_level, isNull, reason: 'the level was accepted');
    expect(_rejection?.problem, problem);
  }

  /// The level's board has [count] cells.
  void thenTheBoardHasCells(int count) {
    expect(_acceptedLevel.board.cells, hasLength(count));
  }

  /// The level starts with [stack] on [cell].
  void thenTheLevelHasTheStack(C cell, ColorStack stack) {
    expect(_acceptedLevel.board.cell(cell), stack);
  }

  /// The level starts with [count] empty cells.
  void thenTheNumberOfEmptyCellsIs(int count) {
    expect(_acceptedLevel.board.emptyCells, hasLength(count));
  }

  SortLevel<C> get _acceptedLevel {
    thenTheLevelIsAccepted();
    return _level!;
  }
}
