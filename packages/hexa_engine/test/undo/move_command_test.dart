import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-31', () {
    test('should_restore_the_state_before_the_move_when_undone', () async {
      // Arrange
      final undo = UndoTestApi().givenThePlayerPlayed(0);

      // Act
      await undo.whenTheCommittedTurnIsUndone();

      // Assert
      undo.thenTheGameIsAtTheStart();
    });

    test('should_restore_the_state_after_the_move_when_redone', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenThePlayerPlayed(0)
          .givenTheCommittedTurnWasUndone();

      // Act
      await undo.whenTheCommittedTurnIsRedone();

      // Assert
      undo.thenTheGameIsTheOneAfterMove(1);
    });
  });
}
