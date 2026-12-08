import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// `HasSavedGameUseCase` says whether there is a game to continue
/// (RN-COM-34, D-218).
void main() {
  group('D-218', () {
    test('should_say_yes_when_the_game_is_saved', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenAnEarlierSavedGame();

      // Act
      await game.whenItIsAskedForASavedGame();

      // Assert
      game.thenThereIsAGameToContinue(true);
    });

    test('should_say_no_when_there_is_no_saved_game', () async {
      // Arrange
      final game = GameUseCasesTestApi();

      // Act
      await game.whenItIsAskedForASavedGame();

      // Assert
      game.thenThereIsAGameToContinue(false);
    });
  });
}
