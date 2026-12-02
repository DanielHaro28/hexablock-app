import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

void main() {
  final center = const HexCoord(0, 0);
  final east = const HexCoord(1, 0);
  final outside = const HexCoord(3, 0);
  final grr = ColorStackMother.of('GRR');

  group('RN-HS-10', () {
    test('should_have_19_cells_when_the_board_is_the_default_one', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons();

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheBoardHasCells(19);
    });

    test('should_use_the_configured_board_when_it_has_another_size', () {
      // Arrange: radius 3 instead of 2 (RNF-11).
      final level = HexaSortTestApi.onHexagons().givenTheBoardShape(
        ShapeSpec(HexTopology.hexagon, [3]),
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheBoardHasCells(37);
    });

    test('should_use_the_cells_of_the_level_when_it_has_its_own_board', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheBoardCells([
        center,
        east,
        const HexCoord(0, 1),
      ]);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheBoardHasCells(3);
    });
  });

  group('RNF-04', () {
    test('should_use_the_whole_grid_when_the_cells_have_two_types', () {
      // Arrange: a level of topology `any` on another cell shape.
      final level = HexaSortTestApi.onTwoCellTypes();

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheBoardHasCells(16);
    });

    test('should_place_an_initial_stack_when_the_cells_have_two_types', () {
      // Arrange
      final level = HexaSortTestApi.onTwoCellTypes().givenAnInitialStack(
        const FakeCoord(1, 2),
        grr,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level
        ..thenTheLevelHasTheStack(const FakeCoord(1, 2), grr)
        ..thenTheNumberOfEmptyCellsIs(15);
    });
  });

  group('D-165', () {
    // A level is a value object: the state that keeps it compares by value.
    test('should_be_equal_when_two_levels_have_the_same_data', () {
      // Arrange
      final level = SortLevelMother.level(initialStacks: {center: grr});

      // Act
      final same = SortLevelMother.level(initialStacks: {center: grr});

      // Assert
      expect(same, level);
      expect(same.hashCode, level.hashCode);
    });

    test('should_differ_when_the_palette_has_another_order', () {
      // Arrange
      final level = SortLevelMother.level();

      // Act
      final reordered = SortLevelMother.level(
        palette: SortLevelMother.palette.reversed.toList(),
      );

      // Assert
      expect(reordered, isNot(level));
    });

    test('should_differ_when_an_initial_stack_changes', () {
      // Arrange
      final level = SortLevelMother.level(initialStacks: {center: grr});

      // Act
      final other = SortLevelMother.level(
        initialStacks: {center: ColorStackMother.of('B')},
      );

      // Assert
      expect(other, isNot(level));
    });
  });

  group('RN-HS-11', () {
    test('should_place_the_initial_stacks_when_the_level_has_them', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons()
          .givenAnInitialStack(center, grr)
          .givenAnInitialStack(east, ColorStackMother.of('B'));

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level
        ..thenTheLevelHasTheStack(center, grr)
        ..thenTheLevelHasTheStack(east, ColorStackMother.of('B'))
        ..thenTheNumberOfEmptyCellsIs(17);
    });

    test('should_be_rejected_when_the_level_has_no_id', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenNoId();

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.incomplete);
    });

    test('should_be_rejected_when_a_part_of_the_level_is_missing', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenNoGoals();

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.incomplete);
    });
  });

  group('RN-HS-12', () {
    test('should_be_accepted_when_every_validation_holds', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons()
          .givenTheGoals(3)
          .givenAnInitialStack(center, grr);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsAccepted();
    });

    test('should_be_rejected_when_the_level_has_no_goal', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheGoals(0);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.goals);
    });

    test('should_be_rejected_when_the_palette_has_two_colors', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenThePalette([
        ColorStackMother.red,
        ColorStackMother.green,
      ]);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.palette);
    });

    test('should_be_rejected_when_the_palette_has_seven_colors', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenThePalette([
        for (final name in ['red', 'green', 'blue', 'yellow', 'purple'])
          TileColor(name),
        const TileColor('teal'),
        const TileColor('pink'),
      ]);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.palette);
    });

    test('should_be_rejected_when_the_palette_repeats_a_color', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenThePalette([
        ColorStackMother.red,
        ColorStackMother.green,
        ColorStackMother.red,
      ]);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.palette);
    });

    test('should_be_rejected_when_the_seed_does_not_fit_in_32_bits', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheSeed(
        Xorshift32.maxSeed + 1,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.seed);
    });

    test('should_be_rejected_when_the_lowest_height_is_above_the_highest', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheGeneration(
        minHeight: 5,
        maxHeight: 3,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.generation);
    });

    test('should_be_rejected_when_a_new_stack_could_meet_a_goal', () {
      // Arrange: RN-HS-22 needs heights below 10.
      final level = HexaSortTestApi.onHexagons().givenTheGeneration(
        maxHeight: 10,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.generation);
    });

    test('should_be_rejected_when_a_stack_has_no_block', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheGeneration(
        maxBlocks: 0,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.generation);
    });

    test('should_be_rejected_when_a_stack_can_have_no_tile', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheGeneration(
        minHeight: 0,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.generation);
    });

    test('should_be_rejected_when_the_board_of_the_level_has_no_cell', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenTheBoardCells([]);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.board);
    });

    test('should_reject_the_configuration_when_the_topology_does_not_know_'
        'the_board', () {
      // Arrange: the default board comes from the app's configuration, so
      // a wrong one is a programming error, not an invalid level.
      final level = HexaSortTestApi.onHexagons().givenTheBoardShape(
        ShapeSpec(FakeTopology.rectangle, [3, 3]),
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheConfigurationIsRejected();
    });

    test('should_be_rejected_when_an_initial_stack_is_outside_the_board', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenAnInitialStack(
        outside,
        grr,
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.stackOutsideBoard);
    });

    test('should_be_rejected_when_two_initial_stacks_share_a_cell', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons()
          .givenAnInitialStack(center, grr)
          .givenAnInitialStack(center, ColorStackMother.of('B'));

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.repeatedStackCell);
    });

    test('should_be_rejected_when_an_initial_stack_uses_another_color', () {
      // Arrange: yellow is not in the palette red, green, blue.
      final level = HexaSortTestApi.onHexagons().givenAnInitialStack(
        center,
        ColorStackMother.of('GY'),
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.stackColor);
    });

    test('should_be_rejected_when_an_initial_top_block_has_10_tiles', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenAnInitialStack(
        center,
        ColorStackMother.tower(ColorStackMother.red, 10),
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.stackTopBlock);
    });

    test('should_be_accepted_when_an_initial_top_block_has_9_tiles', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons().givenAnInitialStack(
        center,
        ColorStackMother.tower(ColorStackMother.red, 9),
      );

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsAccepted();
    });

    test('should_be_rejected_when_the_initial_stacks_fill_the_board', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons()
          .givenInitialStacksEverywhereBut({}, grr);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level.thenTheLevelIsRejectedBecause(SortLevelProblem.noEmptyCell);
    });

    test('should_be_accepted_when_the_initial_stacks_leave_one_cell', () {
      // Arrange
      final level = HexaSortTestApi.onHexagons()
          .givenInitialStacksEverywhereBut({center}, grr);

      // Act
      level.whenTheLevelIsBuilt();

      // Assert
      level
        ..thenTheLevelIsAccepted()
        ..thenTheNumberOfEmptyCellsIs(1);
    });
  });
}
