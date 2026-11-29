import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// Clearing complete lines and scoring them (HL-03): RN-HL-40 to 44 and 60
/// to 64, with the rules as the factory wires them.
void main() {
  final domino = LinesPieceMother.domino();
  final mono = LinesPieceMother.mono();

  /// The row r = −4, the line of E-HL-1 and E-HL-2.
  const rowMinus4 = [
    HexCoord(0, -4),
    HexCoord(1, -4),
    HexCoord(2, -4),
    HexCoord(3, -4),
    HexCoord(4, -4),
  ];

  /// The line q = 4 of E-HL-2.
  const column4 = [
    HexCoord(4, -4),
    HexCoord(4, -3),
    HexCoord(4, -2),
    HexCoord(4, -1),
    HexCoord(4, 0),
  ];

  group('E-HL-1', () {
    HexaLinesTestApi<HexCoord> example() => HexaLinesTestApi.onHexagons()
        .givenTheGame(LinesStateMother.exampleHl1(tray: [domino, mono, mono]));
    const anchor = HexCoord(3, -4);

    test('should_empty_the_row_when_the_domino_completes_it', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game.thenTheBoardIsEmpty();
    });

    test('should_score_27_when_one_line_of_5_is_cleared_with_k_1', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game
        ..thenTheScoreIs(27)
        ..thenTheStreakIs(1);
    });

    test('should_publish_the_placed_piece_and_then_the_cleared_line', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game.thenTheEventsAre([
        PiecePlaced<HexCoord>(0, {
          const HexCoord(3, -4),
          const HexCoord(4, -4),
        }),
        LinesCleared<HexCoord>([rowMinus4], rowMinus4.toSet(), streak: 1),
      ]);
    });
  });

  group('E-HL-2', () {
    HexaLinesTestApi<HexCoord> example({int streak = 0}) =>
        HexaLinesTestApi.onHexagons().givenTheGame(
          LinesStateMother.exampleHl2(tray: [mono, null, null], streak: streak),
        );
    const anchor = HexCoord(4, -4);

    test('should_empty_the_shared_cell_once_when_two_lines_cross', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game
        ..thenTheClearedLinesAre([rowMinus4, column4])
        ..thenTheNumberOfClearedCellsIs(9)
        ..thenTheBoardIsEmpty();
    });

    test('should_score_101_when_two_lines_are_cleared_with_k_1', () {
      // Arrange
      final game = example();

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game.thenTheScoreIs(101);
    });

    test('should_score_151_when_the_turn_before_also_cleared_lines', () {
      // Arrange
      final game = example(streak: 1);

      // Act
      game.whenThePlayerPlaces(0, at: anchor);

      // Assert
      game
        ..thenTheScoreIs(151)
        ..thenTheStreakIs(2);
    });
  });

  group('RN-HL-40', () {
    test('should_clear_a_line_of_another_axis_when_it_is_complete', () {
      // Arrange: the line s = 0 from (−4, 4) to (4, −4), but its centre.
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(
          occupied: [
            for (var q = -4; q <= 4; q++)
              if (q != 0) HexCoord(q, -q),
          ],
          tray: [mono, null, null],
        ),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert: a line of 9, 1 + ⌊45 × 1 × 2 / 2⌋.
      game
        ..thenTheBoardIsEmpty()
        ..thenTheScoreIs(46);
    });

    test('should_clear_nothing_when_no_line_is_complete', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(
          occupied: const [HexCoord(0, -4)],
          tray: [domino, mono, null],
        ),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(1, -4));

      // Assert
      game
        ..thenTheEventsAre([
          PiecePlaced<HexCoord>(0, {
            const HexCoord(1, -4),
            const HexCoord(2, -4),
          }),
        ])
        ..thenTheNumberOfOccupiedCellsIs(3);
    });
  });

  group('RN-HL-41', () {
    test('should_keep_the_cells_off_the_lines_when_clearing', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(
          occupied: const [
            HexCoord(0, -4),
            HexCoord(1, -4),
            HexCoord(2, -4),
            HexCoord(0, 0),
          ],
          tray: [domino, null, null],
        ),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(3, -4));

      // Assert
      game.thenTheOccupiedCellsAre(const [HexCoord(0, 0)]);
    });
  });

  group('RN-HL-60', () {
    test('should_score_only_the_placed_cells_when_no_line_is_cleared', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [domino, null, null], score: 10),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      game.thenTheScoreIs(12);
    });
  });

  group('RN-HL-63', () {
    test('should_reset_the_streak_when_a_turn_clears_no_line', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [mono, null, null], streak: 3),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      game.thenTheStreakIs(0);
    });

    test('should_multiply_the_bonus_by_3_when_the_streak_reaches_5', () {
      // Arrange: E-HL-1 after four turns in a row with lines.
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.exampleHl1(tray: [domino, null, null], streak: 4),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(3, -4));

      // Assert: 2 + 25 × 1 × 3.
      game
        ..thenTheScoreIs(77)
        ..thenTheStreakIs(5);
    });
  });
}
