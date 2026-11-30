import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const second = Duration(seconds: 1);

  group('D-33', () {
    test('should_have_no_capability_when_built_without_any', () async {
      // Arrange
      final session = SessionTestApi();

      // Act
      await session.whenTheSessionIsCreated();

      // Assert
      session
        ..thenTheSessionPlaysTheGame()
        ..thenTheSessionHasNoUndo()
        ..thenTheSessionHasNoTimer();
    });

    test('should_offer_the_capabilities_it_was_built_with', () async {
      // Arrange
      final session = SessionTestApi()
          .givenTheGameCanRedo()
          .givenTheGameIsTimed();

      // Act
      await session.whenTheSessionIsCreated();

      // Assert
      session
        ..thenTheSessionUndoesWithTheHistoryOfTheGame()
        ..thenTheSessionTimesWithTheTimerOfTheGame();
    });

    test('should_undo_through_the_session_when_it_has_undo', () async {
      // Arrange
      final session = SessionTestApi()
          .givenTheGameCanUndo()
          .givenThePlayerPlayed(0);

      // Act
      await session.whenThePlayerUndoes();

      // Assert
      session.thenTheGameIsAtTheStart();
    });
  });

  group('D-113', () {
    test('should_snapshot_only_the_state_when_it_has_no_capability', () async {
      // Arrange
      final session = SessionTestApi().givenThePlayerPlayed(0);

      // Act
      await session.whenTheGameIsSaved();

      // Assert
      session
        ..thenTheSaveKeepsTheGame()
        ..thenTheSaveKeepsNoHistory()
        ..thenTheSaveKeepsNoActiveTime();
    });

    test(
      'should_include_the_last_turn_when_taken_after_submit_returns',
      () async {
        // Arrange
        final session = SessionTestApi()
            .givenTheGameCanUndo()
            .givenThePlayerPlayed(0);

        // Act
        await session.whenTheGameIsSaved();

        // Assert
        session
          ..thenTheSaveKeepsTheGame()
          ..thenTheSaveUndoesTo([0]);
      },
    );

    test(
      'should_include_the_redo_states_when_taken_after_undo_returns',
      () async {
        // Arrange
        final session = SessionTestApi()
            .givenTheGameCanRedo()
            .givenThePlayerPlayed(0)
            .givenThePlayerUndid();

        // Act
        await session.whenTheGameIsSaved();

        // Assert
        session
          ..thenTheSaveUndoesTo([])
          ..thenTheSaveRedoesTo([1]);
      },
    );

    test('should_include_the_active_time_when_the_session_is_timed', () async {
      // Arrange
      final session = SessionTestApi().givenTheGameIsTimed().givenTimePassed(
        second * 4,
      );

      // Act
      await session.whenTheGameIsSaved();

      // Assert
      session.thenTheSaveKeepsTheActiveTime(second * 4);
    });

    test(
      'should_continue_the_same_game_when_rebuilt_from_its_snapshot',
      () async {
        // Arrange: saved at move 1 of 2 after 3 seconds, then the app was
        // closed for a minute (RN-COM-34)
        final session = SessionTestApi()
            .givenASavedGame(
              SnapshotMother.savedGame(
                played: 2,
                undone: 1,
                activeTime: second * 3,
              ),
            )
            .givenTheGameCanRedo()
            .givenTheGameIsTimed()
            .givenTimePassed(second * 60)
            .givenThePlayerResumed();

        // Act
        await session.whenThePlayerRedoes();

        // Assert
        session
          ..thenTheGameIsTheOneAfterMove(2)
          ..thenATurnCanBeUndone()
          ..thenTheActiveTimeIs(second * 3);
      },
    );

    test(
      'should_give_the_saved_game_back_when_a_continued_game_is_saved',
      () async {
        // Arrange: the game continues paused, so the minute does not count
        final session = SessionTestApi()
            .givenASavedGame(
              SnapshotMother.savedGame(
                played: 3,
                undone: 1,
                activeTime: second * 3,
              ),
            )
            .givenTheGameCanRedo()
            .givenTheGameIsTimed()
            .givenTimePassed(second * 60);

        // Act
        await session.whenTheGameIsSaved();

        // Assert
        session.thenTheSaveIsTheOneItContinued();
      },
    );
  });
}
