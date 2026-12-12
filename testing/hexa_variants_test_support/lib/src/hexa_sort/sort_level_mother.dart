import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';

import 'color_stack_mother.dart';

/// Valid Hexa Sort levels for the tests, built in one place (D-176;
/// Khorikov, p. 45).
///
/// Every value has a default, so a test only names the data it is about:
/// the id `sort-any-001`, 1 goal, the palette red, green and blue, the seed
/// and the parameters of E-HS-GEN, and the board of RN-HS-10 for hexagons
/// (radius 2, 19 cells) without initial stacks.
abstract final class SortLevelMother {
  /// The hexagonal topology of every example of 02-RN-HEXA-SORT.
  static const topology = HexTopology();

  /// The board of RN-HS-10 for hexagons: radius 2, 19 cells.
  static final ShapeSpec board = ShapeSpec(HexTopology.hexagon, [2]);

  /// A grid with two cell types (like triangles ▲ and ▼), where a level
  /// of topology `any` is played too (RN-COM-75, RNF-04).
  static const twoCellTypes = FakeCheckeredTopology();

  /// The board on [twoCellTypes]: 4 × 4 cells.
  static final ShapeSpec twoCellTypesBoard = ShapeSpec(FakeTopology.rectangle, [
    4,
    4,
  ]);

  /// The id of the default level.
  static const id = 'sort-any-001';

  /// The goals of the default level.
  static const goals = 1;

  /// The palette of E-HS-GEN: red, green and blue.
  static const palette = [
    ColorStackMother.red,
    ColorStackMother.green,
    ColorStackMother.blue,
  ];

  /// The seed of E-HS-GEN.
  static const seed = 3;

  /// The suggested parameters of RN-HS-21: heights 2 to 6, up to 3 blocks.
  static const generation = SortGeneration(
    minHeight: 2,
    maxHeight: 6,
    maxBlocks: 3,
  );

  /// A level on the radius-2 board with [initialStacks] in place.
  ///
  /// Throws an [InvalidSortLevel] if the data breaks RN-HS-12: a test of
  /// the validations goes through `HexaSortTestApi`.
  static SortLevel<HexCoord> level({
    String id = id,
    int goals = goals,
    List<TileColor> palette = palette,
    int seed = seed,
    SortGeneration generation = generation,
    Map<HexCoord, ColorStack> initialStacks = const {},
    List<HexCoord>? boardCells,
    Map<HexCoord, int> wasps = const {},
    Set<HexCoord> honeyCells = const {},
    Map<HexCoord, int> covered = const {},
  }) {
    final builder = SortLevelBuilder(topology)
      ..withId(id)
      ..withGoals(goals)
      ..withPalette(palette)
      ..withSeed(seed)
      ..withGeneration(generation)
      ..withBoardShape(board);
    if (boardCells != null) builder.withBoardCells(boardCells);
    initialStacks.forEach(builder.withInitialStack);
    wasps.forEach(builder.withWasp);
    honeyCells.forEach(builder.withHoneyCell);
    covered.forEach(builder.withCoveredComb);
    return builder.build();
  }

  /// A level of topology `any` on [twoCellTypes] (RN-COM-75, RNF-04), with
  /// [initialStacks] in place and the defaults of [level].
  static SortLevel<FakeCoord> onTwoCellTypes({
    int goals = goals,
    Map<FakeCoord, ColorStack> initialStacks = const {},
  }) {
    final builder = SortLevelBuilder(twoCellTypes)
      ..withId(id)
      ..withGoals(goals)
      ..withPalette(palette)
      ..withSeed(seed)
      ..withGeneration(generation)
      ..withBoardShape(twoCellTypesBoard);
    initialStacks.forEach(builder.withInitialStack);
    return builder.build();
  }

  /// The levels [levels] by id: the catalog a factory receives (D-125).
  static Map<String, SortLevel<C>> catalog<C extends Coord>(
    Iterable<SortLevel<C>> levels,
  ) => {for (final level in levels) level.id: level};
}
