import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

/// The level is won when the goals met reach those of the level and lost
/// when no cell is left empty (HS-05, RN-HS-52 to 54); each turn scores its
/// transferred tiles and goals (RN-HS-60) and counts one move (RN-HS-61).
/// Every expected board, goal count and score was computed with
/// `sort_resolve` of `tools/reference-sim/hexsim.py`, scored as
/// `sort_play` of `levelkit.py` does. Stacks are written from bottom to
/// top.
void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const southEast = HexCoord(0, 1);
  const west = HexCoord(-1, 0);
  final stack = ColorStackMother.of;

  /// A level of [goals] goals with [stacks] in place, open with [tray] in
  /// the tray. With the default palette, the next stack is the second of
  /// the level's seed, GGGGG; a test with yellow stacks adds yellow to it.
  HexaSortTestApi<HexCoord> openLevel(
    ColorStack? tray,
    Map<HexCoord, ColorStack> stacks, {
    int goals = 1,
    bool withYellow = false,
    int maxPowers = 3,
  }) {
    final game = HexaSortTestApi.onHexagons()
        .givenAPowerLimitOf(maxPowers)
        .givenTheCatalog([
          SortLevelMother.level(
            goals: goals,
            palette: [
              ...SortLevelMother.palette,
              if (withYellow) ColorStackMother.yellow,
            ],
            initialStacks: stacks,
          ),
        ]);
    if (tray != null) game.givenTheTrayOffers(tray);
    return game.givenTheLevelIsOpen(SortLevelMother.id);
  }

  /// [filler] on every cell of the radius-2 board but [empty].
  Map<HexCoord, ColorStack> everywhereBut(
    Set<HexCoord> empty,
    ColorStack filler,
  ) => {
    for (final cell in SortLevelMother.topology.cellsOf(SortLevelMother.board))
      if (!empty.contains(cell)) cell: filler,
  };

  /// The stacks of E-HS-4: placing BRRR on the center meets one goal.
  final goalStacks = {east: stack('GRRRRRR'), southEast: stack('R')};

  group('E-HS-10', () {
    test('should_enter_rescue_when_the_last_stack_fills_the_board', () {
      // Arrange
      final game = openLevel(
        null,
        everywhereBut({center}, stack('GRR')),
        goals: 3,
      );

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheNumberOfEmptyCellsIs(0)
        ..thenTheGameIsInRescue();
    });

    test('should_resume_play_when_the_hammer_frees_a_cell_in_rescue', () {
      // Arrange
      final game = openLevel(
        null,
        everywhereBut({center}, stack('GRR')),
        goals: 3,
      ).givenAStackPlacedOn(center);

      // Act
      game.whenThePlayerHammers(east);

      // Assert
      game
        ..thenTheGameIsPlaying()
        ..thenTheNumberOfEmptyCellsIs(1)
        ..thenTheCellIsEmpty(east)
        ..thenTheTurnTold([const StackRemoved(east)])
        ..thenTheTrayAndGeneratorAreUnchanged()
        ..thenTheScoreIs(0)
        ..thenTheMovesAre(1)
        ..thenThePowerUsesAre(1);
    });

    test('should_reject_non_rescue_moves_when_the_game_is_in_rescue', () {
      // Arrange (RN-POD-21)
      final game = openLevel(
        null,
        everywhereBut({center}, stack('GRR')),
        goals: 3,
      ).givenAStackPlacedOn(center);

      // Act / Assert
      game
        ..whenThePlayerSwaps(center, east)
        ..thenTheMoveIsRejected()
        ..whenThePlayerRerolls()
        ..thenTheMoveIsRejected()
        ..whenThePlayerPlacesTheStackOn(center)
        ..thenTheMoveIsRejected()
        ..thenTheGameIsInRescue()
        ..thenThePowerUsesAre(0);
    });
  });

  group('E-HS-7', () {
    test('should_win_the_level_when_the_turn_meets_its_only_goal', () {
      // Arrange
      final game = openLevel(stack('BRRR'), goalStacks);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheGoalsAre(met: 1, of: 1)
        ..thenTheLevelIsWon();
    });

    test('should_lose_the_level_when_the_stack_fills_the_board_without_'
        'goals', () {
      // Arrange: 18 cells with a red top and a blue stack for the last one.
      final game = openLevel(
        stack('B'),
        everywhereBut({center}, stack('GRR')),
        goals: 3,
        maxPowers: 0,
      );

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheGoalsAre(met: 0, of: 3)
        ..thenTheNumberOfEmptyCellsIs(0)
        ..thenTheLevelIsLost();
    });
  });

  group('RN-HS-52', () {
    test('should_go_on_when_the_goals_met_are_fewer_than_those_of_the_'
        'level', () {
      // Arrange
      final game = openLevel(stack('BRRR'), goalStacks, goals: 2);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheGoalsAre(met: 1, of: 2)
        ..thenTheMoveIsAccepted();
    });

    test('should_finish_the_cascade_when_the_goal_is_met_halfway', () {
      // Arrange: 1 red meets the only goal on the east cell and the 2 greens
      // left on the center still go to the west one (§12).
      final game = openLevel(stack('GGR'), {
        east: stack('BRRRRRRRRR'),
        west: stack('YGGGGGGGG'),
      }, withYellow: true);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: 3 transferred tiles + 2 × 100.
      game
        ..thenTheCellIsEmpty(center)
        ..thenTheBoardHasTheStack(east, stack('B'))
        ..thenTheBoardHasTheStack(west, stack('Y'))
        ..thenTheGoalsAre(met: 2, of: 1)
        ..thenTheScoreIs(203)
        ..thenTheLevelIsWon();
    });

    test('should_reject_another_stack_when_the_level_was_won', () {
      // Arrange: a won level accepts no move (RN-COM-31).
      final game = openLevel(
        stack('BRRR'),
        goalStacks,
      ).givenAStackPlacedOn(center);

      // Act
      game.whenThePlayerPlacesTheStackOn(west);

      // Assert
      game.thenTheMoveIsRejectedBecauseTheGameIsOver();
    });
  });

  group('RN-HS-53', () {
    test('should_go_on_when_the_board_still_has_an_empty_cell', () {
      // Arrange
      final game = openLevel(
        stack('B'),
        everywhereBut({center, west}, stack('GRR')),
        goals: 3,
      );

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheNumberOfEmptyCellsIs(1)
        ..thenTheMoveIsAccepted();
    });

    test('should_reject_another_stack_when_the_level_was_lost', () {
      // Arrange
      final game = openLevel(
        stack('B'),
        everywhereBut({center}, stack('GRR')),
        goals: 3,
        maxPowers: 0,
      ).givenAStackPlacedOn(center);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: every cell is taken, so only the reason tells the end.
      game.thenTheMoveIsRejectedBecauseTheGameIsOver();
    });
  });

  group('RN-HS-54', () {
    test('should_win_the_level_when_the_goal_is_met_and_the_board_is_full', () {
      // Arrange: the goal leaves a green on the east cell and a blue on
      // the center, so no cell gets empty.
      final game = openLevel(stack('BR'), {
        ...everywhereBut({center}, stack('GY')),
        east: stack('GRRRRRRRRR'),
      }, withYellow: true);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheNumberOfEmptyCellsIs(0)
        ..thenTheLevelIsWon();
    });
  });

  group('RN-HS-60', () {
    test('should_score_every_goal_when_a_turn_meets_two', () {
      // Arrange: 1 red meets the east goal and then 2 greens the west one.
      final game = openLevel(
        stack('GGR'),
        {east: stack('BRRRRRRRRR'), west: stack('YGGGGGGGG')},
        goals: 3,
        withYellow: true,
      );

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: 3 transferred tiles + 2 × 100.
      game
        ..thenTheGoalsAre(met: 2, of: 3)
        ..thenTheScoreIs(203);
    });

    test('should_add_the_points_of_each_turn_when_several_are_played', () {
      // Arrange: E-HS-1 scores 2 on the first turn.
      final game = openLevel(stack('BR'), {
        east: stack('GRR'),
        southEast: stack('R'),
      }).givenAStackPlacedOn(center);

      // Act: the next stack, GGGGG, has no green neighbor.
      game.whenThePlayerPlacesTheStackOn(west);

      // Assert
      game.thenTheScoreIs(2);
    });
  });

  group('RNF-11', () {
    test('should_score_with_the_configured_values_when_they_change', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons()
          .givenTheScoring(pointsPerTile: 2, pointsPerGoal: 50)
          .givenTheCatalog([SortLevelMother.level(initialStacks: goalStacks)])
          .givenTheTrayOffers(stack('BRRR'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: 4 tiles × 2 + 50.
      game.thenTheScoreIs(58);
    });
  });

  group('RNF-04', () {
    test('should_lose_the_level_when_the_board_fills_on_two_cell_types', () {
      // Arrange: a level of topology `any` on another cell shape (D-25).
      const last = FakeCoord(1, 0);
      final game = HexaSortTestApi.onTwoCellTypes()
          .givenAPowerLimitOf(0)
          .givenTheCatalog([
            SortLevelMother.onTwoCellTypes(
              goals: 3,
              initialStacks: {
                for (final cell in SortLevelMother.twoCellTypes.cellsOf(
                  SortLevelMother.twoCellTypesBoard,
                ))
                  if (cell != last) cell: stack('GRR'),
              },
            ),
          ])
          .givenTheTrayOffers(stack('B'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(last);

      // Assert
      game.thenTheLevelIsLost();
    });
  });

  group('RN-HS-61', () {
    test('should_count_one_move_when_a_stack_is_placed', () {
      // Arrange
      final game = openLevel(stack('BR'), const {});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheMovesAre(1);
    });

    test('should_count_every_placed_stack_when_several_are_placed', () {
      // Arrange
      final game = openLevel(stack('BR'), const {}).givenAStackPlacedOn(center);

      // Act
      game.whenThePlayerPlacesTheStackOn(west);

      // Assert
      game.thenTheMovesAre(2);
    });

    test('should_count_no_move_when_the_stack_is_rejected', () {
      // Arrange
      final game = openLevel(stack('BR'), {east: stack('G')});

      // Act
      game.whenThePlayerPlacesTheStackOn(east);

      // Assert
      game.thenTheMovesAre(0);
    });
  });
}
