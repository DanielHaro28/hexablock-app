import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

/// Receiving a new tray (HL-04): RN-HL-21, RN-HL-50 and the order of the
/// notifications (RN-HL §11), with the rules as the factory wires them: the
/// rules' events, and then the updated score the engine adds (D-94, D-140).
void main() {
  final mono = LinesPieceMother.mono();

  /// The row r = −4 but (4, −4).
  const rowMinus4ButLast = [
    HexCoord(0, -4),
    HexCoord(1, -4),
    HexCoord(2, -4),
    HexCoord(3, -4),
  ];

  group('RN-HL-21', () {
    test('should_draw_3_new_pieces_when_the_third_piece_is_placed', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [null, mono, null]),
      );

      // Act
      game.whenThePlayerPlaces(1, at: const HexCoord(0, 0));

      // Assert
      game.thenANewTrayIsDrawnFromTheGenerator();
    });

    test('should_draw_nothing_when_two_pieces_are_left', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [mono, mono, mono]),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      game
        ..thenTheTrayIs([null, mono, mono])
        ..thenTheGeneratorAndTheSeedAreKept()
        ..thenNoTrayIsDrawn();
    });

    test('should_draw_nothing_when_one_piece_is_left', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [mono, null, mono]),
      );

      // Act
      game.whenThePlayerPlaces(2, at: const HexCoord(0, 0));

      // Assert
      game
        ..thenTheTrayIs([mono, null, null])
        ..thenTheGeneratorAndTheSeedAreKept()
        ..thenNoTrayIsDrawn();
    });

    test('should_give_the_same_trays_when_the_seed_and_moves_are_the_same', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(
          tray: [mono, mono, mono],
          random: Xorshift32(42),
        ),
      );

      // Act
      game.whenTheSameTurnsArePlayedTwice(const [
        PlacePiece(0, HexCoord(0, 0)),
        PlacePiece(1, HexCoord(1, 0)),
        PlacePiece(2, HexCoord(2, 0)),
      ]);

      // Assert
      game
        ..thenTheTrayIsFull()
        ..thenBothGamesAreTheSame();
    });
  });

  group('RN-HL-50', () {
    test('should_go_on_when_the_last_piece_empties_the_tray', () {
      // Arrange: the end is checked on the new tray, which fits on an
      // almost empty board.
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(tray: [mono, null, null]),
      );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(0, 0));

      // Assert
      game.thenTheGameGoesOn();
    });
  });

  group('RN-HL §11', () {
    test(
      'should_give_the_new_tray_after_the_cleared_lines_among_the_rules_events',
      () {
        // Arrange: the row r = −4 lacks only (4, −4).
        final game = HexaLinesTestApi.onHexagons().givenTheGame(
          LinesStateMother.state(
            occupied: rowMinus4ButLast,
            tray: [mono, null, null],
          ),
        );

        // Act
        game.whenThePlayerPlaces(0, at: const HexCoord(4, -4));

        // Assert
        game.thenTheEventKindsAre([
          PiecePlaced<HexCoord>,
          LinesCleared<HexCoord>,
          TrayRefilled<HexCoord>,
        ]);
      },
    );

    test('should_publish_the_updated_score_after_the_new_tray_when_the_engine_plays_the_turn', () {
      // Arrange: the row r = −4 lacks only (4, −4).
      final game = HexaLinesTestApi.onHexagons().givenTheGame(
        LinesStateMother.state(
          occupied: rowMinus4ButLast,
          tray: [mono, null, null],
        ),
      );

      // Act
      game.whenTheEnginePlays(0, at: const HexCoord(4, -4));

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheEventKindsAre([
          PhaseChanged<HexCoord>,
          PiecePlaced<HexCoord>,
          LinesCleared<HexCoord>,
          TrayRefilled<HexCoord>,
          ScoreChanged<HexCoord>,
          PhaseChanged<HexCoord>,
        ]);
    });
  });
}
