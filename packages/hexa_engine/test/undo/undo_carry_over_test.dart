import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-109', () {
    test('should_keep_the_carried_value_when_a_turn_is_undone', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenTheMovesAreKeptAcrossUndo()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheMovesCountIs(2)
        ..thenTheBoardScoreAndGeneratorAreTheOnesAfterMove(1);
    });

    test('should_keep_the_carried_value_when_a_turn_is_redone', () async {
      // Arrange: back at the start, which still counts 2 moves
      final undo = UndoTestApi()
          .givenTheMovesAreKeptAcrossUndo()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid()
          .givenThePlayerUndid();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert: move 1 counted 1 move of its own
      undo
        ..thenTheMovesCountIs(2)
        ..thenTheBoardScoreAndGeneratorAreTheOnesAfterMove(1);
    });

    test(
      'should_count_on_from_the_kept_value_when_playing_after_undo',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenTheMovesAreKeptAcrossUndo()
            .givenRedoIsAllowed()
            .givenThePlayerPlayed(0)
            .givenThePlayerPlayed(1)
            .givenThePlayerUndid();

        // Act
        await undo.whenThePlayerPlays(2);

        // Assert
        undo.thenTheMovesCountIs(3);
      },
    );

    test('should_keep_the_carried_value_when_undoing_a_saved_turn', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenASavedGameWithChance(
            SnapshotMother.savedGameWithChance(played: 1),
          )
          .givenTheMovesAreKeptAcrossUndo()
          .givenRedoIsAllowed();

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheMovesCountIs(1)
        ..thenTheBoardScoreAndGeneratorAreTheOnesAfterMove(0);
    });

    test('should_save_the_states_as_played_when_snapshotted', () async {
      // Arrange: the game keeps 2 moves; the state of the start has 0
      final undo = UndoTestApi()
          .givenTheMovesAreKeptAcrossUndo()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid();

      // Act
      await undo.whenTheHistoryIsSaved();

      // Assert
      undo.thenTheSaveUndoesTo([0]);
    });
  });
}
