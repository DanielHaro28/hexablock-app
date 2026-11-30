import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-107', () {
    test(
      'should_save_the_states_around_the_current_one_when_snapshotted',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenRedoIsAllowed()
            .givenThePlayerPlayed(0)
            .givenThePlayerPlayed(1)
            .givenThePlayerPlayed(2)
            .givenThePlayerUndid();

        // Act
        await undo.whenTheHistoryIsSaved();

        // Assert
        undo
          ..thenTheSaveUndoesTo([0, 1])
          ..thenTheSaveRedoesTo([3]);
      },
    );

    test(
      'should_save_nothing_to_redo_when_the_history_does_not_allow_redo',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenUndoIsLimitedTo(1)
            .givenThePlayerPlayed(0)
            .givenThePlayerUndid();

        // Act
        await undo.whenTheHistoryIsSaved();

        // Assert
        undo.thenTheSaveRedoesTo([]);
      },
    );

    test('should_save_nothing_when_no_turn_was_played', () async {
      // Arrange
      final undo = UndoTestApi();

      // Act
      await undo.whenTheHistoryIsSaved();

      // Assert
      undo
        ..thenTheSaveUndoesTo([])
        ..thenTheSaveRedoesTo([]);
    });

    test(
      'should_undo_the_saved_turns_when_continued_from_a_snapshot',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenASavedGame(SnapshotMother.savedGame(played: 3))
            .givenThePlayerUndid()
            .givenThePlayerUndid();

        // Act
        await undo.whenThePlayerUndoes();

        // Assert
        undo
          ..thenTheGameIsAtTheStart()
          ..thenNothingCanBeUndone();
      },
    );

    test('should_redo_the_saved_turns_in_order_when_continued', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenASavedGame(SnapshotMother.savedGame(played: 3, undone: 2))
          .givenRedoIsAllowed()
          .givenThePlayerRedid();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert
      undo
        ..thenTheGameIsTheOneAfterMove(3)
        ..thenNothingCanBeRedone();
    });

    test('should_give_back_the_same_snapshot_when_continued_from_it', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenASavedGame(SnapshotMother.savedGame(played: 3, undone: 2))
          .givenRedoIsAllowed();

      // Act
      await undo.whenTheHistoryIsSaved();

      // Assert
      undo
        ..thenTheSaveUndoesTo([0])
        ..thenTheSaveRedoesTo([2, 3]);
    });

    test(
      'should_keep_only_the_last_turns_when_the_snapshot_exceeds_the_limit',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenASavedGame(SnapshotMother.savedGame(played: 3))
            .givenUndoIsLimitedTo(1)
            .givenThePlayerUndid();

        // Act
        await undo.whenThePlayerUndoes();

        // Assert
        undo
          ..thenTheGameIsTheOneAfterMove(2)
          ..thenTheSaveUndoesTo([]);
      },
    );

    test(
      'should_drop_the_redo_states_when_the_history_does_not_allow_redo',
      () async {
        // Arrange
        final undo = UndoTestApi().givenASavedGame(
          SnapshotMother.savedGame(played: 2, undone: 1),
        );

        // Act
        await undo.whenTheHistoryIsCreated();

        // Assert
        undo
          ..thenNothingCanBeRedone()
          ..thenTheSaveRedoesTo([]);
      },
    );

    test(
      'should_keep_the_turns_chained_when_crossing_the_continued_state',
      () async {
        // Arrange: the game continues at move 2
        final undo = UndoTestApi()
            .givenASavedGame(SnapshotMother.savedGame(played: 3, undone: 1))
            .givenRedoIsAllowed()
            .givenThePlayerUndid() // move 1
            .givenThePlayerRedid(); // move 2

        // Act
        await undo.whenThePlayerRedoes();

        // Assert
        undo
          ..thenTheGameIsTheOneAfterMove(3)
          ..thenTheSaveUndoesTo([0, 1, 2])
          ..thenTheSaveRedoesTo([]);
      },
    );

    test(
      'should_drop_the_oldest_saved_turn_when_a_move_exceeds_the_limit',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenASavedGame(SnapshotMother.savedGame(played: 2))
            .givenUndoIsLimitedTo(2);

        // Act
        await undo.whenThePlayerPlays(3);

        // Assert
        undo.thenTheSaveUndoesTo([1, 2]);
      },
    );

    test('should_discard_the_saved_redo_when_a_new_move_is_made', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenASavedGame(SnapshotMother.savedGame(played: 2, undone: 1))
          .givenRedoIsAllowed();

      // Act
      await undo.whenThePlayerPlays(3);

      // Assert
      undo
        ..thenNothingCanBeRedone()
        ..thenTheSaveUndoesTo([0, 1]);
    });

    test('should_restore_the_generator_when_undoing_a_saved_turn', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenASavedGameWithChance(SnapshotMother.savedGameWithChance())
          .givenUndoIsLimitedTo(1);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo.thenTheGeneratorIsTheStartingOne();
    });

    test('should_keep_the_move_in_each_committed_turn_when_played', () async {
      // Arrange
      final undo = UndoTestApi().givenThePlayerPlayed(0);

      // Act
      await undo.whenThePlayerPlays(1);

      // Assert
      undo.thenTheCommittedTurnIsTheMoveOn(1);
    });
  });
}
