import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

/// A block of 10 or more tiles leaves the board inside the cascade and
/// meets a goal (HS-04, RN-HS-50, 51). Every expected board was computed
/// with `sort_resolve` of `tools/reference-sim/hexsim.py`. Stacks are
/// written from bottom to top. The points of E-HS-4 follow RN-HS-60 with
/// the values of D-12 (HS-05).
void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const southEast = HexCoord(0, 1);
  final stack = ColorStackMother.of;
  const red = ColorStackMother.red;

  /// The default level, of 1 goal, with [stacks] in place, open with
  /// [tray] in the tray. The next stack is the second of the level's seed,
  /// GGGGG.
  HexaSortTestApi<HexCoord> openLevel(
    ColorStack tray,
    Map<HexCoord, ColorStack> stacks,
  ) => HexaSortTestApi.onHexagons()
      .givenTheCatalog([SortLevelMother.level(initialStacks: stacks)])
      .givenTheTrayOffers(tray)
      .givenTheLevelIsOpen(SortLevelMother.id);

  group('E-HS-4', () {
    test('should_remove_the_block_when_a_transfer_makes_it_10_tiles', () {
      // Arrange
      final game = openLevel(stack('BRRR'), {
        east: stack('GRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('B'))
        ..thenTheBoardHasTheStack(east, stack('G'))
        ..thenTheCellIsEmpty(southEast);
    });

    test('should_count_one_goal_when_a_block_of_10_is_removed', () {
      // Arrange
      final game = openLevel(stack('BRRR'), {
        east: stack('GRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheGoalsAre(met: 1, of: 1);
    });

    test('should_score_104_when_4_tiles_are_transferred_and_a_goal_is_met', () {
      // Arrange
      final game = openLevel(stack('BRRR'), {
        east: stack('GRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: 4 transferred tiles + 100 (RN-HS-60).
      game.thenTheScoreIs(104);
    });

    test('should_tell_the_goal_right_after_the_transfer_that_met_it', () {
      // Arrange
      final game = openLevel(stack('BRRR'), {
        east: stack('GRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: RN-HS-45 and the order of RN-HS §11.
      game.thenTheTurnTold([
        StackPlaced(center, stack('BRRR')),
        const StackTransferred(center, east, red, 3),
        const StackTransferred(southEast, east, red, 1),
        const GoalCompleted(east, red, 10),
        StackOffered(stack('GGGGG')),
      ]);
    });
  });

  group('E-HS-5', () {
    test('should_leave_the_last_origin_when_the_goal_is_met_before_it_'
        'transfers', () {
      // Arrange
      final game = openLevel(stack('BRR'), {
        east: stack('GRRRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: the south-east R is evaluated again and has no red
      // neighbor left (RN-HS-51).
      game
        ..thenTheBoardHasTheStack(center, stack('B'))
        ..thenTheBoardHasTheStack(east, stack('G'))
        ..thenTheBoardHasTheStack(southEast, stack('R'))
        ..thenTheGoalsAre(met: 1, of: 1);
    });

    test('should_stop_the_transfers_of_the_group_when_its_goal_is_met', () {
      // Arrange
      final game = openLevel(stack('BRR'), {
        east: stack('GRRRRRRRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheTurnTold([
        StackPlaced(center, stack('BRR')),
        const StackTransferred(center, east, red, 2),
        const GoalCompleted(east, red, 10),
        StackOffered(stack('GGGGG')),
      ]);
    });
  });

  group('RN-HS-50', () {
    test('should_remove_the_whole_block_and_count_one_goal_when_it_has_'
        '12_tiles', () {
      // Arrange: 9 + 3 (§12).
      final game = openLevel(stack('RRR'), {east: stack('GRRRRRRRRR')});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheCellIsEmpty(center)
        ..thenTheBoardHasTheStack(east, stack('G'))
        ..thenTheGoalsAre(met: 1, of: 1)
        ..thenTheTurnTold([
          StackPlaced(center, stack('RRR')),
          const StackTransferred(center, east, red, 3),
          const GoalCompleted(east, red, 12),
          StackOffered(stack('GGGGG')),
        ]);
    });

    test('should_free_the_cell_when_the_block_was_the_whole_stack', () {
      // Arrange
      final game = openLevel(stack('R'), {east: stack('RRRRRRRRR')});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheCellIsEmpty(center)
        ..thenTheCellIsEmpty(east)
        ..thenTheGoalsAre(met: 1, of: 1);
    });

    test('should_count_no_goal_when_no_block_reaches_10', () {
      // Arrange: E-HS-1 leaves a block of 4.
      final game = openLevel(stack('BR'), {
        east: stack('GRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheGoalsAre(met: 0, of: 1);
    });
  });

  group('RN-HS-51', () {
    test('should_go_on_with_the_destination_when_the_goal_uncovers_a_'
        'matching_top', () {
      // Arrange: the 10 blues leave a green on top of the east stack,
      // which then joins the green of the placed one.
      final game = openLevel(stack('GGGBBB'), {east: stack('GBBBBBBB')});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('GGGG'))
        ..thenTheCellIsEmpty(east)
        ..thenTheGoalsAre(met: 1, of: 1);
    });
  });
}
