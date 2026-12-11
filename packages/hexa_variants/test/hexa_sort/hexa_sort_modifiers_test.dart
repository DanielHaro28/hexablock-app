import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const west = HexCoord(-1, 0);
  const southEast = HexCoord(0, 1);
  const northEast = HexCoord(2, -1);
  final stack = ColorStackMother.of;

  group('E-HS-12', () {
    test('should_exclude_a_stack_when_a_wasp_guards_it', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([
            SortLevelMother.level(
              initialStacks: {east: stack('GRR'), west: stack('BR')},
              wasps: {east: 2},
            ),
          ])
          .givenTheTrayOffers(stack('R'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('RR'))
        ..thenTheBoardHasTheStack(east, stack('GRR'))
        ..thenTheBoardHasTheStack(west, stack('B'));
    });
  });

  group('E-HS-13', () {
    for (final countdown in [1, 2]) {
      test('should_open_the_covered_cell_only_when_its_last_goal_is_met '
          '(countdown $countdown)', () {
        // Arrange
        final game = HexaSortTestApi.onHexagons()
            .givenTheCatalog([
              SortLevelMother.level(
                goals: 2,
                initialStacks: {east: stack('GRRRRRR'), southEast: stack('R')},
                covered: {northEast: countdown},
              ),
            ])
            .givenTheTrayOffers(stack('BRRR'))
            .givenTheLevelIsOpen(SortLevelMother.id);

        // Act
        game.whenThePlayerPlacesTheStackOn(center);

        // Assert
        game
          ..thenTheCellAllowsPlacement(northEast, allowed: countdown == 1)
          ..thenTheCountdownChangedAfterTheGoal(
            northEast,
            SortCountdownKind.coveredComb,
            countdown - 1,
          );
      });
    }
  });

  group('E-HS-14', () {
    test('should_score_204_when_four_tiles_move_and_the_goal_is_on_honey', () {
      // Arrange: RN-HS-13 permits a stack on honey once play starts.
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([
            SortLevelMother.level(
              initialStacks: {southEast: stack('R')},
              honeyCells: {east},
            ),
          ])
          .givenStacksAlreadyOnTheBoard({east: stack('GRRRRRR')})
          .givenTheTrayOffers(stack('BRRR'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheScoreIs(204);
    });

    test(
      'should_score_honey_bonus_again_when_a_second_goal_completes_on_it',
      () {
        // Arrange (RN-HS-103: the honey mark stays on the cell)
        final game = HexaSortTestApi.onHexagons()
            .givenTheCatalog([
              SortLevelMother.level(
                goals: 3,
                initialStacks: {southEast: stack('R')},
                honeyCells: {east},
              ),
            ])
            .givenStacksAlreadyOnTheBoard({
              east: stack('GGGGGGRRRRRR'),
              northEast: stack('GGGG'),
            })
            .givenTheTrayOffers(stack('BRRR'))
            .givenTheLevelIsOpen(SortLevelMother.id);

        // Act: first goal clears R on east (4 + 200), then 4 G transfer from
        // northEast onto east's 6 G (second goal on the same honey cell, +4 + 200).
        game.whenThePlayerPlacesTheStackOn(center);

        // Assert
        game
          ..thenTheGoalsAre(met: 2, of: 3)
          ..thenTheScoreIs(408);
      },
    );
  });
  group('RN-HS-100', () {
    test('should_reject_placement_and_omit_it_from_neighbors_when_a_cell_is_a_hole', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([
            SortLevelMother.level(boardCells: [east, west]),
          ])
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheMoveIsRejected()
        ..thenTheCellDoesNotExist(center);
    });
  });

  group('RN-HS-102', () {
    test('should_transfer_again_in_the_same_turn_when_a_wasp_leaves', () {
      // Arrange
      const guarded = HexCoord(1, -1);
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([
            SortLevelMother.level(
              initialStacks: {
                east: stack('GRRRRRR'),
                southEast: stack('R'),
                guarded: stack('GG'),
              },
              wasps: {guarded: 1},
            ),
          ])
          .givenTheTrayOffers(stack('BRRR'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(guarded, stack('GGG'))
        ..thenTheCountdownChangedAfterTheGoal(
          guarded,
          SortCountdownKind.wasp,
          0,
        );
    });

    test(
      'should_keep_blocking_when_a_wasp_countdown_drops_from_two_to_one',
      () {
        // Arrange
        const guarded = HexCoord(1, -1);
        final game = HexaSortTestApi.onHexagons()
            .givenAPowerLimitOf(3)
            .givenTheCatalog([
              SortLevelMother.level(
                goals: 3,
                initialStacks: {
                  east: stack('GRRRRRR'),
                  southEast: stack('R'),
                  guarded: stack('GG'),
                },
                wasps: {guarded: 2},
              ),
            ])
            .givenTheTrayOffers(stack('BRRR'))
            .givenTheLevelIsOpen(SortLevelMother.id);

        // Act
        game.whenThePlayerPlacesTheStackOn(center);

        // Assert
        game
          ..thenTheBoardHasTheStack(guarded, stack('GG'))
          ..thenTheCountdownChangedAfterTheGoal(
            guarded,
            SortCountdownKind.wasp,
            1,
          )
          ..whenThePlayerHammers(guarded)
          ..thenTheMoveIsRejected()
          ..thenThePowerUsesAre(0);
      },
    );

    test('should_enter_rescue_when_only_covered_cells_remain_and_an_unguarded_stack_exists', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons()
          .givenAPowerLimitOf(3)
          .givenTheCatalog([
            SortLevelMother.level(
              boardCells: [west, center, east],
              initialStacks: {west: stack('R')},
              wasps: {west: 2},
              covered: {east: 2},
            ),
          ])
          .givenTheTrayOffers(stack('B'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheGameIsInRescue();
    });

    test(
      'should_offer_no_rescue_powers_when_every_stack_on_the_board_has_a_wasp',
      () {
        // Arrange
        final level = SortLevelMother.level(
          boardCells: [west, center],
          initialStacks: {west: stack('R')},
          wasps: {west: 2},
        );
        final rules = HexaSortFactory<HexCoord>(
          {level.id: level},
          SortScoringConfig(pointsPerTile: 1, pointsPerGoal: 100),
          maxPowers: 3,
        ).createRules();
        final state = SortStateMother.state(
          level: level,
          stacks: {west: stack('R')},
          wasps: {west: 2},
        );

        // Act / Assert
        expect(rules.rescuePowers(state), isEmpty);
      },
    );

    for (final power in ['hammer', 'swap from', 'swap to']) {
      test(
        'should_reject_${power.replaceAll(' ', '_')}_when_a_wasp_guards_the_target',
        () {
          // Arrange
          final game = HexaSortTestApi.onHexagons()
              .givenTheCatalog([
                SortLevelMother.level(
                  initialStacks: {east: stack('RR'), west: stack('B')},
                  wasps: {east: 1},
                ),
              ])
              .givenTheLevelIsOpen(SortLevelMother.id);

          // Act
          switch (power) {
            case 'hammer':
              game.whenThePlayerHammers(east);
            case 'swap from':
              game.whenThePlayerSwaps(east, west);
            case 'swap to':
              game.whenThePlayerSwaps(west, east);
          }

          // Assert
          game
            ..thenTheMoveIsRejected()
            ..thenThePowerUsesAre(0);
        },
      );
    }
  });

  group('RN-HS-104', () {
    final level = SortLevelMother.level(
      boardCells: [west, center, east],
      initialStacks: {west: stack('R')},
      covered: {east: 1},
    );

    test('should_reject_a_stack_when_the_cell_is_covered', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons()
          .givenTheCatalog([level])
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(east);

      // Assert
      game.thenTheMoveIsRejected();
    });

    test(
      'should_lose_when_only_covered_cells_remain_and_no_rescue_is_available',
      () {
        // Arrange
        final game = HexaSortTestApi.onHexagons()
            .givenAPowerLimitOf(0)
            .givenTheCatalog([level])
            .givenTheTrayOffers(stack('B'))
            .givenTheLevelIsOpen(SortLevelMother.id);

        // Act
        game.whenThePlayerPlacesTheStackOn(center);

        // Assert
        game.thenTheLevelIsLost();
      },
    );
  });
}
