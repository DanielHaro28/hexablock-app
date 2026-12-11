import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_lines_test_api.dart';

void main() {
  final mono = LinesPieceMother.mono();
  final domino = LinesPieceMother.domino();
  final line = LinesPieceMother.lineOf3();
  final triangle = LinesPieceMother.triangle();
  const center = LinesStateMother.exampleHl4LastCell;
  final empty = LinesStateMother.exampleHl4Empty;
  final blocked = LinesStateMother.fullBut(
    empty,
    tray: [domino, line, triangle],
  ).copyWith(score: 200, streak: 2);

  group('E-HL-5', () {
    test('should_enter_rescue_when_no_piece_fits', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(
            LinesStateMother.beforeExampleHl4(tray: [mono, null, null]),
          )
          .givenTheNextTrayIs([domino, line, triangle]);

      // Act
      game.whenTheEnginePlays(0, at: center);

      // Assert
      game.thenTheGameIsInRescue();
    });

    test('should_clear_the_bomb_area_when_rescuing_the_game', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(blocked)
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game
        ..thenTheEmptyCellsAre({
          ...empty,
          center,
          const HexCoord(0, -1),
          const HexCoord(1, -1),
          const HexCoord(1, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 1),
          const HexCoord(-1, 0),
        })
        ..thenTheNumberOfOccupiedCellsIs(45)
        ..thenTheScoreIs(200)
        ..thenTheStreakIs(2)
        ..thenTheGameIsPlaying();
    });
  });

  group('E-HL-6', () {
    test('should_resume_with_an_extra_mono_when_using_the_drop', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(blocked)
          .givenTheGameIsInRescue();

      // Act
      game.whenTheEngineUsesDrop();

      // Assert
      game
        ..thenTheTrayHasPieces(4)
        ..thenTheLastPieceIsAMono()
        ..thenTheScoreIs(200)
        ..thenTheStreakIs(2)
        ..thenTheGameIsPlaying();
    });

    test('should_keep_the_tray_when_only_the_drop_is_played', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state(tray: [domino, line, triangle]))
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEnginePlays(3, at: center);

      // Assert
      game
        ..thenNoTrayIsDrawn()
        ..thenTheTrayIs([domino, line, triangle, null])
        ..thenTheScoreIs(1);
    });

    test('should_refill_when_the_drop_is_the_last_piece_played', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state(tray: [mono, mono, mono]))
          .givenTheNextTrayIs([domino, line, triangle])
          .givenTheEngineHasUsedDrop()
          .givenTheEngineHasPlayed(0, at: const HexCoord(-1, 0))
          .givenTheEngineHasPlayed(1, at: const HexCoord(1, 0))
          .givenTheEngineHasPlayed(2, at: const HexCoord(0, 1));

      // Act
      game.whenTheEnginePlays(3, at: center);

      // Assert
      game.thenTheTrayIs([domino, line, triangle]);
    });
  });

  group('RN-POD-04 and RN-POD-10', () {
    test('should_keep_the_use_when_the_bomb_would_clear_nothing', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state());

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game.thenTheEngineRejectedThePower(uses: 0);
    });

    test('should_reject_a_second_drop_when_one_remains_in_the_tray', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(3)
          .givenTheGame(LinesStateMother.state())
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEngineUsesDrop();

      // Assert
      game.thenTheEngineRejectedThePower(uses: 1);
    });

    test('should_reject_a_power_when_the_configured_limit_is_reached', () {
      // Arrange
      final game = HexaLinesTestApi.onHexagons()
          .givenThePowerLimit(1)
          .givenTheGame(blocked)
          .givenTheEngineHasUsedDrop();

      // Act
      game.whenTheEngineUsesBomb(center);

      // Assert
      game.thenTheEngineRejectedThePower(uses: 1);
    });
  });

  group('RN-HL-92', () {
    test(
      'should_keep_the_piece_count_and_make_a_move_possible_when_rerolling',
      () {
        // Arrange
        final game = HexaLinesTestApi.onHexagons()
            .givenThePowerLimit(3)
            .givenTheGame(blocked.copyWith(tray: [domino, null, triangle]))
            .givenTheNextTrayIs([for (var i = 0; i < 20; i++) domino])
            .givenTheGameIsInRescue();

        // Act
        game.whenTheEngineUsesNewTray();

        // Assert
        game
          ..thenTheTrayHasPieces(2)
          ..thenTheLastPieceIsAMono()
          ..thenTheGeneratorMoved()
          ..thenTheScoreIs(200)
          ..thenTheStreakIs(2)
          ..thenTheGameIsPlaying();
      },
    );
  });
}
