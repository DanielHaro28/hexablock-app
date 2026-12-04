import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `UndoMoveUseCase` undoes the last turn of any game that allows it and
/// saves the game (RF-34, RF-53, D-33, D-113).
void main() {
  group('RN-COM-61', () {
    test('should_empty_the_cell_again_when_the_last_turn_is_undone', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheGameCanUndo()
          .givenTheCellIsTaken(1);

      // Act
      await game.whenThePlayerUndoes();

      // Assert
      game.thenTheCellIsEmptyAgain(1);
    });

    test('should_save_the_restored_game_when_a_turn_is_undone', () async {
      // Arrange: the game was saved with the cell taken
      final game = GameUseCasesTestApi()
          .givenTheGameCanUndo()
          .givenTheCellIsTaken(1)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenThePlayerUndoes();

      // Assert (D-113)
      game.thenTheSavedGameIsTheCurrentOne();
    });

    test(
      'should_save_the_history_without_the_turn_when_it_is_undone',
      () async {
        // Arrange: two turns that can be undone
        final game = GameUseCasesTestApi()
            .givenTheGameCanUndo(turns: 2)
            .givenTheCellIsTaken(0)
            .givenTheCellIsTaken(1);

        // Act
        await game.whenThePlayerUndoes();

        // Assert: only the first turn is left to undo (D-113)
        game.thenTheSavedGameCanUndo(1);
      },
    );

    test('should_answer_before_the_save_ends_when_a_turn_is_undone', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheGameCanUndo()
          .givenTheCellIsTaken(1)
          .givenSavingTheGameWaits();

      // Act
      await game.whenThePlayerUndoes();

      // Assert (D-37)
      game.thenTheUndoAnsweredBeforeTheSave();
    });
  });

  group('RN-COM-60', () {
    test('should_refuse_when_the_game_cannot_undo', () async {
      // Arrange: like Hexa Lines (D-33)
      final game = GameUseCasesTestApi().givenTheCellIsTaken(1);

      // Act
      await game.whenThePlayerUndoes();

      // Assert
      game.thenThereIsNothingToUndo();
    });

    test('should_refuse_when_no_turn_was_played', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenTheGameCanUndo();

      // Act
      await game.whenThePlayerUndoes();

      // Assert
      game.thenThereIsNothingToUndo();
    });

    test(
      'should_refuse_the_second_undo_when_the_game_undoes_one_turn',
      () async {
        // Arrange: like Hexa Merge (RN-HM-80)
        final game = await GameUseCasesTestApi()
            .givenTheGameCanUndo()
            .givenTheCellIsTaken(0)
            .givenTheCellIsTaken(1)
            .givenThePlayerHasUndone();

        // Act
        await game.whenThePlayerUndoes();

        // Assert
        game.thenThereIsNothingToUndo();
      },
    );
  });

  group('RN-COM-63', () {
    test('should_refuse_when_the_game_was_lost', () async {
      // Arrange: one cell, so taking it fills the board (defeat)
      final game = GameUseCasesTestApi()
          .givenAGameOf(1)
          .givenTheGameCanUndo()
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerUndoes();

      // Assert
      game.thenThereIsNothingToUndo();
    });
  });
}
