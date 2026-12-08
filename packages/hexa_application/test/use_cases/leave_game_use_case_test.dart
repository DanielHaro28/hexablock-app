import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `LeaveGameUseCase` removes the saved game of the game the player leaves
/// (RN-COM-35, D-216).
void main() {
  group('RN-COM-35', () {
    test('should_remove_the_saved_game_when_the_player_leaves', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenAnEarlierSavedGame();

      // Act
      await game.whenThePlayerLeaves();

      // Assert
      game.thenThereIsNoSavedGame();
    });

    test('should_not_write_it_back_when_a_save_was_waiting', () async {
      // Arrange
      final game = GameUseCasesTestApi()
          .givenTheCellIsTaken(0)
          .givenSavingTheGameWaits()
          .givenAnEarlierSavedGame();
      await game.whenThePlayerLeaves();

      // Act
      await game.whenTheWaitingSavesAreWritten();

      // Assert
      game.thenThereIsNoSavedGame();
    });
  });
}
