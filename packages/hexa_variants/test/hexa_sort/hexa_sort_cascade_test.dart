import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

/// The cascade of transfers after a stack is placed (HS-03, RN-HS-40 to
/// 45). Every expected board was computed with `sort_resolve` of
/// `tools/reference-sim/hexsim.py`. Stacks are written from bottom to top.
void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const southEast = HexCoord(0, 1);
  const west = HexCoord(-1, 0);
  const farEast = HexCoord(2, 0);
  final stack = ColorStackMother.of;
  const red = ColorStackMother.red;
  const blue = ColorStackMother.blue;

  /// The default level with [stacks] in place, open with [tray] in the
  /// tray. The next stack is the second of the level's seed, GGGGG.
  HexaSortTestApi<HexCoord> openLevel(
    ColorStack tray,
    Map<HexCoord, ColorStack> stacks,
  ) => HexaSortTestApi.onHexagons()
      .givenTheCatalog([SortLevelMother.level(initialStacks: stacks)])
      .givenTheTrayOffers(tray)
      .givenTheLevelIsOpen(SortLevelMother.id);

  group('E-HS-1', () {
    test('should_move_every_red_block_to_the_biggest_when_a_red_stack_is_'
        'placed', () {
      // Arrange
      final game = openLevel(stack('BR'), {
        east: stack('GRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheBoardHasTheStack(center, stack('B'))
        ..thenTheBoardHasTheStack(east, stack('GRRRR'))
        ..thenTheCellIsEmpty(southEast);
    });

    test('should_transfer_the_placed_stack_first_when_it_is_an_origin', () {
      // Arrange
      final game = openLevel(stack('BR'), {
        east: stack('GRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: the placed cell, then the neighbors clockwise (RN-HS-42).
      game.thenTheTurnTold([
        StackPlaced(center, stack('BR')),
        const StackTransferred(center, east, red, 1),
        const StackTransferred(southEast, east, red, 1),
        StackOffered(stack('GGGGG')),
      ]);
    });
  });

  group('E-HS-2', () {
    test('should_move_the_block_to_the_placed_stack_when_both_tie', () {
      // Arrange
      final game = openLevel(stack('RR'), {east: stack('GRR')});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('RRRR'))
        ..thenTheBoardHasTheStack(east, stack('G'));
    });
  });

  group('E-HS-3', () {
    test('should_go_on_with_the_origin_when_its_new_top_matches_a_'
        'neighbor', () {
      // Arrange
      final game = openLevel(stack('RR'), {
        east: stack('BBR'),
        farEast: stack('GBBB'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('RRR'))
        ..thenTheCellIsEmpty(east)
        ..thenTheBoardHasTheStack(farEast, stack('GBBBBB'));
    });

    test('should_tell_each_transfer_in_order_when_the_cascade_goes_on', () {
      // Arrange
      final game = openLevel(stack('RR'), {
        east: stack('BBR'),
        farEast: stack('GBBB'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: RN-HS-45 and the order of RN-HS §11.
      game.thenTheTurnTold([
        StackPlaced(center, stack('RR')),
        const StackTransferred(east, center, red, 1),
        const StackTransferred(east, farEast, blue, 2),
        StackOffered(stack('GGGGG')),
      ]);
    });
  });

  group('E-HS-8', () {
    test('should_move_the_blocks_to_the_first_tied_neighbor_clockwise_when_'
        'the_placed_stack_is_smaller', () {
      // Arrange
      final game = openLevel(stack('R'), {
        west: stack('GRR'),
        east: stack('BRR'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheCellIsEmpty(center)
        ..thenTheBoardHasTheStack(west, stack('G'))
        ..thenTheBoardHasTheStack(east, stack('BRRRRR'));
    });

    test('should_transfer_the_placed_stack_and_then_the_neighbors_clockwise_'
        'when_a_neighbor_wins', () {
      // Arrange
      final game = openLevel(stack('R'), {
        west: stack('GRR'),
        east: stack('BRR'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheTurnTold([
        StackPlaced(center, stack('R')),
        const StackTransferred(center, east, red, 1),
        const StackTransferred(west, east, red, 2),
        StackOffered(stack('GGGGG')),
      ]);
    });
  });

  group('RN-HS-42', () {
    test('should_go_on_with_the_destination_when_it_now_matches_another_'
        'neighbor', () {
      // Arrange: after taking the placed R, the east stack ties with the
      // one further east, which then moves onto it (step 7).
      final game = openLevel(stack('GR'), {
        east: stack('GRRR'),
        farEast: stack('BRRRR'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('G'))
        ..thenTheBoardHasTheStack(east, stack('GRRRRRRRR'))
        ..thenTheBoardHasTheStack(farEast, stack('B'));
    });

    test('should_transfer_nothing_when_no_neighbor_has_the_top_color', () {
      // Arrange: red is under green, so it does not count (RN-HS-41).
      final game = openLevel(stack('BR'), {east: stack('RRG')});

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheBoardHasTheStack(center, stack('BR'))
        ..thenTheBoardHasTheStack(east, stack('RRG'))
        ..thenTheTurnTold([
          StackPlaced(center, stack('BR')),
          StackOffered(stack('GGGGG')),
        ]);
    });
  });

  group('RN-HS-40', () {
    test('should_free_the_cell_when_the_origin_is_left_empty', () {
      // Arrange
      final game = openLevel(stack('BR'), {
        east: stack('GRR'),
        southEast: stack('R'),
      });

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: the emptied cell takes a stack again (§12): 19 cells
      // minus the 2 still occupied.
      game.thenTheStackCanGoOnCells(17, occupied: {center, east});
    });
  });

  group('RNF-04', () {
    test('should_resolve_the_cascade_when_the_cells_have_two_types', () {
      // Arrange: a level of topology `any` on another cell shape (D-25).
      final game = HexaSortTestApi.onTwoCellTypes()
          .givenTheCatalog([
            SortLevelMother.onTwoCellTypes(
              initialStacks: {const FakeCoord(2, 0): stack('GRR')},
            ),
          ])
          .givenTheTrayOffers(stack('BR'))
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(const FakeCoord(1, 0));

      // Assert
      game
        ..thenTheBoardHasTheStack(const FakeCoord(1, 0), stack('B'))
        ..thenTheBoardHasTheStack(const FakeCoord(2, 0), stack('GRRR'));
    });
  });
}
