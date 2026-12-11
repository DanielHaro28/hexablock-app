import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const southEast = HexCoord(0, 1);
  const northEast = HexCoord(2, -1);
  final stack = ColorStackMother.of;

  HexaSortTestApi<HexCoord> openLevel(
    Map<HexCoord, ColorStack> stacks, {
    int maxPowers = 3,
  }) => HexaSortTestApi.onHexagons()
      .givenAPowerLimitOf(maxPowers)
      .givenTheCatalog([SortLevelMother.level(initialStacks: stacks)])
      .givenTheLevelIsOpen(SortLevelMother.id);

  group('E-HS-11', () {
    test('should_resolve_both_stacks_in_selection_order_when_swapped', () {
      // Arrange
      final game = openLevel({
        center: stack('GB'),
        east: stack('RRR'),
        southEast: stack('R'),
        northEast: stack('BB'),
      });

      // Act
      game.whenThePlayerSwaps(center, east);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('RRRR'))
        ..thenTheBoardHasTheStack(east, stack('G'))
        ..thenTheCellIsEmpty(southEast)
        ..thenTheBoardHasTheStack(northEast, stack('BBB'))
        ..thenTheTurnTold([
          const StacksSwapped(center, east),
          const StackTransferred(southEast, center, ColorStackMother.red, 1),
          const StackTransferred(east, northEast, ColorStackMother.blue, 1),
        ])
        ..thenTheTrayAndGeneratorAreUnchanged()
        ..thenTheScoreIs(2)
        ..thenTheMovesAre(0)
        ..thenThePowerUsesAre(1);
    });
  });

  group('RN-HS-91', () {
    test('should_reject_the_hammer_when_the_cell_is_empty', () {
      // Arrange
      final game = openLevel({east: stack('R')});

      // Act
      game.whenThePlayerHammers(center);

      // Assert
      game.thenTheMoveIsRejected();
    });

    test('should_reject_the_hammer_when_the_cell_is_outside_the_board', () {
      // Arrange
      final game = openLevel({east: stack('R')});

      // Act
      game.whenThePlayerHammers(const HexCoord(3, 0));

      // Assert
      game.thenTheMoveIsRejected();
    });
  });

  group('RN-HS-92', () {
    test('should_reject_a_swap_when_the_two_stacks_are_equal', () {
      // Arrange
      final game = openLevel({center: stack('BR'), east: stack('BR')});

      // Act
      game.whenThePlayerSwaps(center, east);

      // Assert
      game.thenTheMoveIsRejected();
    });

    test('should_reject_a_swap_when_one_cell_is_empty', () {
      // Arrange
      final game = openLevel({center: stack('BR')});

      // Act
      game.whenThePlayerSwaps(center, east);

      // Assert
      game.thenTheMoveIsRejected();
    });
  });

  group('RN-HS-93', () {
    test('should_advance_the_generator_once_when_rerolling_the_tray', () {
      // Arrange
      final game = openLevel({center: stack('BR')});

      // Act
      game.whenThePlayerRerolls();

      // Assert
      game
        ..thenTheTrayOffers(stack('GGGGG'))
        ..thenTheTrayWasDrawnFromTheGenerator()
        ..thenTheTurnTold([StackOffered(stack('GGGGG'))])
        ..thenTheMovesAre(0)
        ..thenTheScoreIs(0)
        ..thenThePowerUsesAre(1);
    });

    test('should_draw_from_the_advanced_generator_when_rerolling_again', () {
      // Arrange
      final game = openLevel({}).givenTheTrayWasRerolled();

      // Act
      game.whenThePlayerRerolls();

      // Assert
      game
        ..thenTheTrayWasDrawnFromTheGenerator()
        ..thenThePowerUsesAre(2);
    });
  });

  group('RN-POD-10', () {
    test(
      'should_reject_a_different_power_when_the_shared_limit_is_reached',
      () {
        // Arrange
        final game = openLevel({
          center: stack('BR'),
        }, maxPowers: 1).givenTheTrayWasRerolled();

        // Act
        game.whenThePlayerHammers(center);

        // Assert
        game
          ..thenTheMoveIsRejected()
          ..thenTheBoardHasTheStack(center, stack('BR'))
          ..thenThePowerUsesAre(1);
      },
    );
  });
}
