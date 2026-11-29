import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';
import '../support/lines_piece_mother.dart';
import '../support/lines_state_mother.dart';

void main() {
  group('D-116', () {
    checkVariantFamilyContract(
      HexaLinesTestApi.onHexagons().variant,
      NewGameOptions(seed: 42),
      usesChance: true,
      levelBased: false,
    );
  });

  group('RN-HL-10', () {
    test('should_use_the_configured_board_when_the_game_is_new', () {
      // Arrange: radius 2 instead of the default 4 (RNF-11).
      final game = HexaLinesTestApi.onHexagons().givenTheBoard(
        ShapeSpec(HexTopology.hexagon, [2]),
      );

      // Act
      game.whenANewGameStarts();

      // Assert
      game.thenTheBoardHasCells(19);
    });

    test('should_throw_when_the_topology_does_not_know_the_board_shape', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenTheBoard(
        ShapeSpec(FakeTopology.rectangle, [3, 3]),
      );

      // Act
      game.whenTheVariantIsConfigured();

      // Assert
      game.thenTheConfigurationIsRejected();
    });
  });

  group('RN-HL-11', () {
    test('should_start_with_an_empty_board_when_the_game_is_new', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons();

      // Act
      game.whenANewGameStarts(seed: 42);

      // Assert
      game
        ..thenTheBoardHasCells(61)
        ..thenTheNumberOfEmptyCellsIs(61);
    });
  });

  group('RN-HL-20', () {
    test(
      'should_draw_the_tray_in_order_from_the_seed_when_the_game_is_new',
      () {
        // Arrange: the values of RN-HL-24 for seed 42, computed outside the
        // code under test (see lines_piece_source_test.dart).
        final game = HexaLinesTestApi.onHexagons();

        // Act
        game.whenANewGameStarts(seed: 42);

        // Assert
        game
          ..thenTheTrayIs([
            LinesPieceMother.table(3, 4),
            LinesPieceMother.table(4, 0),
            LinesPieceMother.table(4, 0),
          ])
          ..thenTheGeneratorIs(Xorshift32(1441438134));
      },
    );
  });

  group('RN-COM-41', () {
    test('should_start_the_same_game_when_the_seed_is_the_same', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons();

      // Act
      game.whenTwoGamesStartWithTheSeed(7);

      // Assert
      game.thenBothGamesAreTheSame();
    });
  });

  group('RN-COM-45', () {
    test('should_record_the_seed_when_the_game_is_new', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons();

      // Act
      game.whenANewGameStarts(seed: 7);

      // Assert
      game.thenTheSeedIs(7);
    });
  });

  group('RN-HL-80', () {
    test('should_offer_no_undo_and_no_timer_when_the_game_is_new', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons();

      // Act
      game.whenANewGameStarts(seed: 7);

      // Assert
      game.thenThereIsNoUndoAndNoTimer();
    });
  });

  group('RN-HL-32', () {
    test('should_place_a_piece_through_the_engine_when_the_move_is_valid', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons().givenANewGame(seed: 7);

      // Act
      game.whenTheEnginePlays(0, at: const HexCoord(0, 0));

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenOnlyTheSlotIsEmptied(0);
    });
  });

  group('RNF-11', () {
    test('should_score_with_the_configured_values_when_lines_clear', () {
      // Arrange: E-HL-1 with 10 points per line cell instead of 5.
      final game = HexaLinesTestApi.onHexagons()
          .givenPointsPerLineCell(10)
          .givenTheGame(
            LinesStateMother.exampleHl1(
              tray: [LinesPieceMother.domino(), null, null],
            ),
          );

      // Act
      game.whenThePlayerPlaces(0, at: const HexCoord(3, -4));

      // Assert: 2 + ⌊50 × 1 × 2 / 2⌋.
      game.thenTheScoreIs(52);
    });
  });
}
