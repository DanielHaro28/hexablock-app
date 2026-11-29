import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// Ending the game when nothing fits (HL-05): RN-HL-50 to 52, E-HL-4 and the
/// edge cases of section 12. The end is the default `evaluate` of the
/// engine, checked after the lines are cleared and the new tray is drawn.
void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line3 = LinesPieceMother.lineOf3();
  final triangle = LinesPieceMother.triangle();

  /// The 9 empty cells of E-HL-4: no two are neighbours and no line is
  /// complete.
  final exampleEmpty = {
    const HexCoord(4, -4),
    const HexCoord(-1, -3),
    const HexCoord(1, -2),
    const HexCoord(3, -1),
    const HexCoord(-2, 0),
    const HexCoord(-4, 1),
    const HexCoord(2, 2),
    const HexCoord(0, 3),
    const HexCoord(-3, 4),
  };

  /// Where the turn puts a mono so that the board becomes that of E-HL-4.
  const lastCell = HexCoord(0, 0);

  /// The board of E-HL-4 with [lastCell] still empty, before the turn.
  LinesState<HexCoord> beforeExample(List<LinesPiece<HexCoord>?> tray) =>
      LinesStateMother.fullBut({...exampleEmpty, lastCell}, tray: tray);

  group('E-HL-4', () {
    test('should_end_the_game_when_no_piece_of_the_tray_fits', () {
      // Arrange: the last piece leaves the board of E-HL-4 and draws the
      // tray {domino, line of 3, triangle of 3}.
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(beforeExample([mono, null, null]))
          .givenTheNextTrayIs([domino, line3, triangle]);

      // Act
      game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game
        ..thenTheEmptyCellsAre(exampleEmpty)
        ..thenTheTrayIs([domino, line3, triangle])
        ..thenTheGameIsLost();
    });

    test('should_go_on_when_the_mono_of_the_tray_fits', () {
      // Arrange: the same board with the tray {domino, line of 3, mono}.
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(beforeExample([mono, null, null]))
          .givenTheNextTrayIs([domino, line3, mono]);

      // Act
      game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game
        ..thenTheEmptyCellsAre(exampleEmpty)
        ..thenTheTrayIs([domino, line3, mono])
        ..thenTheGameGoesOn();
    });
  });

  group('RN-HL-51', () {
    test('should_end_the_game_when_none_of_the_pieces_left_fits', () {
      // Arrange: two pieces are left, so no tray is drawn (section 12).
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(beforeExample([mono, domino, line3]))
          .givenNoTrayIsDrawn();

      // Act
      game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game
        ..thenTheTrayIs([null, domino, line3])
        ..thenTheGameIsLost();
    });

    test(
      'should_go_on_when_one_piece_left_fits_although_the_other_does_not',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenTheGame(beforeExample([mono, domino, mono]))
            .givenNoTrayIsDrawn();

        // Act
        game.whenThePlayerPlaces(0, at: lastCell);

        // Assert
        game
          ..thenTheTrayIs([null, domino, mono])
          ..thenTheGameGoesOn();
      },
    );
  });

  group('RN-HL-50', () {
    test('should_clear_the_lines_before_checking_the_end_when_the_piece_fills_the_board', () {
      // Arrange: only (0, 0) is empty, so the mono fills the board and
      // completes every line; the domino left fits once they are cleared.
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(
            LinesStateMother.fullBut({lastCell}, tray: [mono, domino, null]),
          )
          .givenNoTrayIsDrawn();

      // Act
      game.whenThePlayerPlaces(0, at: lastCell);

      // Assert
      game
        ..thenTheNumberOfEmptyCellsIs(61)
        ..thenTheGameGoesOn();
    });
  });

  group('RN-HL-52', () {
    test('should_go_on_without_a_victory_when_the_board_is_left_empty', () {
      // Arrange: E-HL-2, whose mono clears the whole board.
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(LinesStateMother.exampleHl2(tray: [mono, mono, null]))
          .givenNoTrayIsDrawn();

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(4, -4));

      // Assert
      game
        ..thenTheNumberOfEmptyCellsIs(61)
        ..thenTheGameGoesOn();
    });
  });

  group('RN-HL §11', () {
    test(
      'should_publish_the_end_of_the_game_last_when_the_engine_plays_the_turn',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenTheGame(beforeExample([mono, null, null]))
            .givenTheNextTrayIs([domino, line3, triangle]);

        // Act
        game.whenTheEnginePlays(0, at: lastCell);

        // Assert
        game
          ..thenTheEndOfTheGameIsPublishedLast()
          ..thenTheGameIsOver();
      },
    );

    test('should_reject_any_move_when_the_game_is_over', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenTheGame(beforeExample([mono, null, null]))
          .givenTheNextTrayIs([domino, line3, triangle])
          .givenTheEngineHasPlayed(0, at: lastCell);

      // Act
      game.whenTheEnginePlays(0, at: const HexCoord(4, -4));

      // Assert
      game.thenTheMoveIsRejectedBecauseTheGameIsOver();
    });
  });
}
