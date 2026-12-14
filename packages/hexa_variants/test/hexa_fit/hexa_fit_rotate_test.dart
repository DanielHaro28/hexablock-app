import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

import '../support/hexa_fit_test_api.dart';

void main() {
  const a = FitStateMother.pieceA;
  const b = FitStateMother.pieceB;
  const turn = HexTopology.clockwise;

  group('E-HF-1', () {
    test('should_turn_a_one_step_when_the_player_rotates_it', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit
        ..thenThePieceIsTurnedTo(a, {
          const HexCoord(0, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 2),
        })
        ..thenTheGameGoesOn();
    });
  });

  group('E-HEX-1', () {
    test('should_return_to_the_original_orientation_when_turned_six_times', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerRotatesRepeatedly(a, turn, 6);

      // Assert
      fit
        ..thenTheTurnsAcceptedAre(6)
        ..thenThePieceHasTheOrientation(a, FitLevelMother.arc.toSet());
    });
  });

  group('RN-HF-31', () {
    test('should_leave_the_other_pieces_as_they_were_when_one_is_turned', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit.thenThePieceHasTheOrientation(b, FitLevelMother.triangle.toSet());
    });

    test('should_reject_the_turn_when_the_piece_is_already_placed', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit.thenTheMoveIsRejected();
    });

    test('should_reject_the_turn_when_the_rotation_is_of_another_grid', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(),
      );

      // Act
      fit.whenThePlayerRotates(a, const Rotation('x90'));

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('D-114', () {
    test('should_reject_the_turn_when_the_piece_stays_the_same', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.start(FitLevelMother.threeSingles()),
      );

      // Act
      fit.whenThePlayerRotates(a, turn);

      // Assert
      fit.thenTheMoveIsRejected();
    });
  });

  group('RN-HF-61', () {
    test('should_not_count_a_move_when_a_piece_is_turned', () {
      // Arrange
      final fit = HexaFitTestApi.onHexagons().givenTheGame(
        FitStateMother.afterStep4(),
      );

      // Act
      fit.whenThePlayerRotates(b, turn);

      // Assert
      fit
        ..thenThePieceIsTurnedTo(b, {
          const HexCoord(0, 0),
          const HexCoord(0, 1),
          const HexCoord(-1, 1),
        })
        ..thenTheMovesAre(2);
    });
  });
}
