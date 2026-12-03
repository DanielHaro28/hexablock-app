import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_sort_test_api.dart';

/// Placing the stack of the tray (HS-02). The default level has the seed
/// of E-HS-GEN: its first stacks are RRBG, GGGGG and BBRGG, computed with
/// `tools/reference-sim/levelkit.py` (`tray_sequence`).
void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  final first = ColorStackMother.of('RRBG');
  final second = ColorStackMother.of('GGGGG');
  final third = ColorStackMother.of('BBRGG');

  /// The default level, open on hexagons.
  HexaSortTestApi<HexCoord> openLevel({Map<HexCoord, ColorStack>? stacks}) =>
      HexaSortTestApi.onHexagons()
          .givenTheCatalog([
            SortLevelMother.level(initialStacks: stacks ?? const {}),
          ])
          .givenTheLevelIsOpen(SortLevelMother.id);

  group('RN-HS-30', () {
    test('should_put_the_stack_of_the_tray_on_the_cell_when_it_is_empty', () {
      // Arrange
      final game = openLevel();

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheBoardHasTheStack(center, first)
        ..thenTheNumberOfEmptyCellsIs(18);
    });

    test('should_offer_every_empty_cell_when_the_level_has_stacks', () {
      // Arrange
      final game = HexaSortTestApi.onHexagons().givenTheCatalog([
        SortLevelMother.level(
          initialStacks: {east: ColorStackMother.of('GRR')},
        ),
      ]);

      // Act
      game.whenTheLevelOpens(SortLevelMother.id);

      // Assert
      game.thenTheStackCanGoOnCells(18, occupied: {east});
    });

    test('should_reject_the_stack_when_the_cell_is_off_the_board', () {
      // Arrange: the board has radius 2.
      final game = openLevel();

      // Act
      game.whenThePlayerPlacesTheStackOn(const HexCoord(3, 0));

      // Assert
      game.thenTheMoveIsRejected();
    });
  });

  group('E-HS-6', () {
    test('should_reject_the_stack_when_the_cell_is_occupied', () {
      // Arrange
      final game = openLevel(stacks: {east: ColorStackMother.of('GRR')});

      // Act
      game.whenThePlayerPlacesTheStackOn(east);

      // Assert: nothing changes and the tray offers the same stack.
      game
        ..thenTheMoveIsRejected()
        ..thenTheTrayOffers(first);
    });
  });

  group('RN-HS-31', () {
    test('should_reject_the_stack_when_a_placed_stack_is_on_the_cell', () {
      // Arrange
      final game = openLevel().givenAStackPlacedOn(center);

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game
        ..thenTheMoveIsRejected()
        ..thenTheTrayOffers(second);
    });
  });

  group('RN-HS-20', () {
    test('should_offer_the_next_stack_of_the_seed_when_a_stack_is_placed', () {
      // Arrange
      final game = openLevel();

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheTrayOffers(second);
    });

    test('should_keep_drawing_from_the_seed_when_another_stack_is_placed', () {
      // Arrange: no stack is next to another, so nothing is transferred.
      final game = openLevel().givenAStackPlacedOn(const HexCoord(-2, 0));

      // Act
      game.whenThePlayerPlacesTheStackOn(const HexCoord(2, 0));

      // Assert
      game
        ..thenTheBoardHasTheStack(const HexCoord(2, 0), second)
        ..thenTheTrayOffers(third);
    });
  });

  group('RN-HS-60', () {
    test('should_score_nothing_when_a_stack_is_placed', () {
      // Arrange
      final game = openLevel();

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert
      game.thenTheScoreIs(0);
    });
  });

  group('RN-COM-25', () {
    test('should_tell_the_placed_stack_and_then_the_new_one_when_placing', () {
      // Arrange
      final game = openLevel();

      // Act
      game.whenThePlayerPlacesTheStackOn(center);

      // Assert: the order of RN-HS §11.
      game.thenTheTurnTold([StackPlaced(center, first), StackOffered(second)]);
    });
  });

  group('RNF-04', () {
    test('should_place_the_stack_when_the_cells_have_two_types', () {
      // Arrange: a level of topology `any` on another cell shape (D-25).
      final game = HexaSortTestApi.onTwoCellTypes()
          .givenTheCatalog([SortLevelMother.onTwoCellTypes()])
          .givenTheLevelIsOpen(SortLevelMother.id);

      // Act
      game.whenThePlayerPlacesTheStackOn(const FakeCoord(1, 0));

      // Assert
      game
        ..thenTheBoardHasTheStack(const FakeCoord(1, 0), first)
        ..thenTheTrayOffers(second);
    });
  });
}
