import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `RedoMoveUseCase` redoes the last undone turn of any game that allows it
/// and saves the game (RF-33, RF-53, D-33, D-113).
void main() {
  group('RN-HF-80', () {
    test('should_take_the_cell_again_when_the_undone_turn_is_redone', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenTheGameCanUndoAndRedo()
          .givenTheCellIsTaken(1)
          .givenThePlayerHasUndone();

      // Act
      await game.whenThePlayerRedoes();

      // Assert
      game.thenTheCellIsTakenAgain(1);
    });

    test('should_save_the_restored_game_when_a_turn_is_redone', () async {
      // Arrange: the game was saved with the cell empty
      final game = await GameUseCasesTestApi()
          .givenTheGameCanUndoAndRedo()
          .givenTheCellIsTaken(1)
          .givenThePlayerHasUndone();

      // Act
      await game.whenThePlayerRedoes();

      // Assert (D-113)
      game.thenTheSavedGameIsTheCurrentOne();
    });

    test(
      'should_save_the_history_without_the_turn_when_it_is_redone',
      () async {
        // Arrange: two turns were undone
        final game = await GameUseCasesTestApi()
            .givenTheGameCanUndoAndRedo()
            .givenTheCellIsTaken(0)
            .givenTheCellIsTaken(1)
            .givenThePlayerHasUndone();
        await game.whenThePlayerUndoes();

        // Act
        await game.whenThePlayerRedoes();

        // Assert: one turn can still be redone (D-113)
        game
          ..thenTheSavedGameCanUndo(1)
          ..thenTheSavedGameCanRedo(1);
      },
    );

    test('should_answer_before_the_save_ends_when_a_turn_is_redone', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenTheGameCanUndoAndRedo()
          .givenTheCellIsTaken(1)
          .givenThePlayerHasUndone();
      game.givenSavingTheGameWaits();

      // Act
      await game.whenThePlayerRedoes();

      // Assert (D-37)
      game.thenTheRedoAnsweredBeforeTheSave();
    });
  });

  group('RN-COM-60', () {
    test('should_refuse_when_the_game_cannot_redo', () async {
      // Arrange: like Hexa Merge, whose undo has no redo (RN-HM-80)
      final game = await GameUseCasesTestApi()
          .givenTheGameCanUndo()
          .givenTheCellIsTaken(1)
          .givenThePlayerHasUndone();

      // Act
      await game.whenThePlayerRedoes();

      // Assert
      game.thenThereIsNothingToRedo();
    });

    test('should_refuse_when_the_game_cannot_undo_at_all', () async {
      // Arrange: like Hexa Lines (D-33)
      final game = GameUseCasesTestApi().givenTheCellIsTaken(1);

      // Act
      await game.whenThePlayerRedoes();

      // Assert
      game.thenThereIsNothingToRedo();
    });

    test('should_refuse_when_nothing_was_undone', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheGameCanUndoAndRedo()
          .givenTheCellIsTaken(1);

      // Act
      await game.whenThePlayerRedoes();

      // Assert
      game.thenThereIsNothingToRedo();
    });
  });

  group('RN-HF-82', () {
    test('should_refuse_when_a_new_turn_followed_the_undo', () async {
      // Arrange
      final game = await GameUseCasesTestApi()
          .givenTheGameCanUndoAndRedo()
          .givenTheCellIsTaken(0)
          .givenThePlayerHasUndone();
      game.givenTheCellIsTaken(2);

      // Act
      await game.whenThePlayerRedoes();

      // Assert
      game.thenThereIsNothingToRedo();
    });
  });
}
