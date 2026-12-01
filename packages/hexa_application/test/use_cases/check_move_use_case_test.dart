import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-138', () {
    test('should_find_no_reason_when_the_move_would_be_played', () async {
      // Arrange
      final game = GameUseCasesTestApi();

      // Act
      await game.whenThePlayerChecks(0);

      // Assert
      game.thenTheMoveWouldBePlayed();
    });

    test('should_give_the_reason_when_the_move_would_be_rejected', () async {
      // Arrange
      final game = GameUseCasesTestApi().givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerChecks(0);

      // Assert
      game.thenTheMoveWouldBeRejectedBecauseTheCellIsTaken(0);
    });

    test('should_leave_the_game_as_it_was_when_checking', () async {
      // Arrange
      final game = GameUseCasesTestApi();

      // Act
      await game.whenThePlayerChecks(0);

      // Assert
      game.thenTheGameIsAsItWas();
    });
  });
}
