import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// Hexa Lines on a topology with two cell types (like triangles ▲ and ▼),
/// to show that the variant assumes no cell shape (RNF-04, D-25).
void main() {
  final mono = LinesPieceMother.of(const [FakeCoord(0, 0)]);
  final domino = LinesPieceMother.of(const [FakeCoord(0, 0), FakeCoord(1, 0)]);

  group('D-116', () {
    checkVariantFamilyContract(
      HexaLinesTestApi.onTwoCellTypes().variant,
      NewGameOptions(seed: 42),
      usesChance: true,
      levelBased: false,
    );
  });

  group('RN-HL-31', () {
    /// A game whose first slot holds a single even cell.
    HexaLinesTestApi<FakeCoord> withEvenMono() =>
        HexaLinesTestApi.onTwoCellTypes().givenTheGame(
          LinesStateMother.onTwoCellTypes(tray: [mono, null, null]),
        );

    test('should_reject_when_the_anchor_is_of_another_cell_type', () {
      // Arrange
      final game = withEvenMono();

      // Act
      game.whenThePlayerChecks(0, at: const FakeCoord(1, 0)); // odd cell

      // Assert
      game.thenTheMoveDoesNotFit();
    });

    test('should_accept_when_the_anchor_is_of_the_same_cell_type', () {
      // Arrange
      final game = withEvenMono();

      // Act
      game.whenThePlayerChecks(0, at: const FakeCoord(1, 1)); // even cell

      // Assert
      game.thenTheMoveFits();
    });
  });

  group('RN-HL-40', () {
    test('should_clear_and_score_a_row_when_it_is_complete_on_any_shape', () {
      // Arrange: row y = 0 of the 4 × 4 board but its last two cells.
      final game = HexaLinesTestApi.onTwoCellTypes().givenTheGame(
        LinesStateMother.onTwoCellTypes(
          occupied: const [FakeCoord(0, 0), FakeCoord(1, 0)],
          tray: [domino, null, null],
        ),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const FakeCoord(2, 0)); // even

      // Assert: 2 cells + ⌊5 × 4 × 1 × 2 / 2⌋.
      game
        ..thenTheBoardIsEmpty()
        ..thenTheScoreIs(22);
    });
  });

  group('RN-HL-21', () {
    test(
      'should_draw_a_full_tray_when_the_last_piece_is_placed_on_any_shape',
      () {
        // Arrange
        final game = HexaLinesTestApi.onTwoCellTypes().givenTheGame(
          LinesStateMother.onTwoCellTypes(tray: [mono, null, null]),
        );

        // Act
        game.whenThePlayerPlaces(0, at: const FakeCoord(0, 0));

        // Assert
        game
          ..thenTheTrayIsFull()
          ..thenTheGeneratorMoved();
      },
    );
  });
}
