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
