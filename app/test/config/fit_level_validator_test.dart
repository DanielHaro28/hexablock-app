import 'package:flutter_test/flutter_test.dart';

import '../support/level_json_mother.dart';
import '../support/level_validator_test_api.dart';

/// `FitLevelValidator` decides which downloaded Hexa Fit levels the app
/// keeps (LVL-01): it reads the section and builds the level as a game
/// would, and never throws (RN-COM-71, RN-COM-76, SEC-MOB-06, D-200).
void main() {
  group('E-HF-NIVEL', () {
    test('should_accept_the_level_when_it_is_the_example', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.fitHex001(),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-fit');

      // Assert
      validation.thenItIsAccepted();
    });

    test('should_reject_the_level_when_the_pieces_cover_more_cells', () {
      // Arrange: (a).
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.fitHex001WithPieceA('shape', [
          [0, 0],
          [1, 0],
          [1, 1],
          [2, 1],
        ]),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-fit');

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_the_solution_leaves_the_figure', () {
      // Arrange: (d).
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.fitHex001WithSolutionOfA([
          [3, 0],
          [2, 0],
          [1, 1],
        ]),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-fit');

      // Assert
      validation.thenItIsRejected();
    });

    test('should_reject_the_level_when_the_solution_changes_a_shape', () {
      // Arrange: (f), which only the app checks (D-19).
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.fitHex001WithALine(),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-fit');

      // Assert
      validation.thenItIsRejected();
    });
  });

  group('RN-COM-76', () {
    test('should_reject_the_level_when_the_app_does_not_offer_the_shape', () {
      // Arrange
      final validation = LevelValidatorTestApi().givenTheLevel(
        LevelJsonMother.fitHex001(),
      );

      // Act
      validation.whenItIsCheckedFor(gameId: 'hexa-fit', topology: 'square');

      // Assert
      validation.thenItIsRejected();
    });
  });
}
