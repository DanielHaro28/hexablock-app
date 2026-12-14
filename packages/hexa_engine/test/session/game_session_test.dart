import 'package:hexa_engine/hexa_engine.dart';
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
        ..thenTheSessionHasNoTimer()
        ..thenTheSessionHasNoPowers();
    });

    test('should_offer_the_capabilities_it_was_built_with', () async {
      // Arrange
      final session = SessionTestApi()
          .givenTheGameCanRedo()
          .givenTheGameIsTimed()
          .givenAGameWithPowers();

      // Act
      await session.whenTheSessionIsCreated();

      // Assert
      session
        ..thenTheSessionUndoesWithTheHistoryOfTheGame()
        ..thenTheSessionTimesWithTheTimerOfTheGame()
        ..thenTheSessionOffersItsPowers()
        ..thenThePowerLimitIs(2);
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
        ..thenTheSaveKeepsNoActiveTime()
        ..thenTheSaveRecordsRescue(false);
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

  group('RN-POD-03', () {
    test(
      'should_leave_undo_steps_unchanged_when_a_power_keeps_the_board',
      () async {
        // Arrange
        final session = SessionTestApi()
            .givenAGameWithPowers()
            .givenTheGameCanUndo()
            .givenThePlayerPlayed(0);

        // Act
        await session.whenThePlayerObservesTheBoard();

        // Assert
        session.thenTheGameCanUndoTurns(1);
      },
    );

    test('should_clear_redo_when_a_new_power_keeps_the_board', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers()
          .givenTheGameCanRedo()
          .givenThePlayerPlayed(0)
          .givenThePlayerUndid();

      // Act
      await session.whenThePlayerObservesTheBoard();

      // Assert
      session.thenNoTurnCanBeRedone();
    });

    test(
      'should_keep_the_non_board_power_effect_when_redoing_after_undo',
      () async {
        // Arrange
        final session = SessionTestApi()
            .givenAGameWithPowers()
            .givenTheGameCanRedo()
            .givenThePlayerPlayed(0)
            .givenThePlayerUsedPower(FakePower.observe)
            .givenThePlayerUndid();

        // Act
        await session.whenThePlayerRedoes();

        // Assert
        session
          ..thenTheFirstCellIsOccupied()
          ..thenTheGameHasUsedPowers(1)
          ..thenTheStateMatchesStepsAfterMove(2);
      },
    );
  });

  group('RN-POD-24', () {
    test('should_not_undo_when_the_game_is_in_rescue', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 1)
          .givenTheGameCanUndo()
          .givenThePlayerPlayed(0);

      // Act
      await session.whenThePlayerUndoes();

      // Assert
      session
        ..thenNoTurnCanBeUndone()
        ..thenTheFirstCellIsOccupied()
        ..thenThePhaseIs(const RescuePhase());
    });

    test('should_clear_undo_history_when_a_turn_rescues_the_game', () async {
      // Arrange (D-281)
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 1)
          .givenTheGameCanUndo()
          .givenThePlayerPlayed(0);

      // Act
      await session.whenThePlayerUsesPower(FakePower.clear);

      // Assert
      session
        ..thenThePhaseIs(const PlayingPhase())
        ..thenNoTurnCanBeUndone();
    });

    test('should_allow_undoing_only_turns_played_after_a_rescue', () async {
      // Arrange (D-281): defeat on 2-cell board, rescue cell 0 (clears undo),
      // clear cell 1 while playing, then play a normal move on cell 0
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 2)
          .givenTheGameCanUndo()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUsedPower(FakePower.clear, cell: 0)
          .givenThePlayerUsedPower(FakePower.clear, cell: 1)
          .givenThePlayerPlayed(0);

      // Act
      await session.whenThePlayerUndoes();

      // Assert: undoes back to move 4 and only move 4 remains (pre-rescue gone)
      session
        ..thenThePhaseIs(const PlayingPhase())
        ..thenTheStateMatchesStepsAfterMove(4)
        ..thenTheGameCanUndoTurns(1);
    });

    test(
      'should_save_empty_undo_history_when_preparing_a_rescue_turn',
      () async {
        // Arrange (D-281)
        final session = SessionTestApi()
            .givenAGameWithPowers(cells: 1)
            .givenTheGameCanUndo()
            .givenThePlayerPlayed(0);

        // Act
        await session.whenThePlayerCommitsPreparedPower(FakePower.clear);

        // Assert
        session
          ..thenThePhaseIs(const PlayingPhase())
          ..thenTheSaveUndoesTo([])
          ..thenTheSaveRecordsRescue(false);
      },
    );
  });

  group('RN-POD-12', () {
    test('should_keep_the_power_use_when_undoing_a_board_change', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers()
          .givenTheGameCanUndo()
          .givenThePlayerPlayed(0)
          .givenThePlayerUsedPower(FakePower.clear);

      // Act
      await session.whenThePlayerUndoes();

      // Assert
      session
        ..thenTheFirstCellIsOccupied()
        ..thenTheGameHasUsedPowers(1);
    });
  });

  group('RN-POD-22', () {
    test('should_record_rescue_when_saving_a_game_in_rescue', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 1)
          .givenThePlayerPlayed(0);

      // Act
      await session.whenTheGameIsSaved();

      // Assert
      session
        ..thenTheSaveKeepsTheGame()
        ..thenTheSaveRecordsRescue(true);
    });

    test('should_record_rescue_when_saving_a_paused_rescue', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 1)
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused();

      // Act
      await session.whenTheGameIsSaved();

      // Assert
      session.thenTheSaveRecordsRescue(true);
    });

    test('should_resume_in_rescue_when_the_saved_game_was_in_rescue', () async {
      // Arrange
      final session = SessionTestApi().givenAGameWithPowers().givenASavedGame(
        SnapshotMother.savedGameInRescue(),
      );

      // Act
      await session.whenThePlayerResumes();

      // Assert
      session.thenThePhaseIs(const RescuePhase());
    });

    test('should_keep_the_active_time_when_waiting_in_rescue', () async {
      // Arrange
      final session = SessionTestApi()
          .givenAGameWithPowers(cells: 1)
          .givenTheGameIsTimed()
          .givenTimePassed(second * 3)
          .givenThePlayerPlayed(0)
          .givenTimePassed(second * 5);

      // Act
      await session.whenTheGameIsSaved();

      // Assert
      session.thenTheSaveKeepsTheActiveTime(second * 3);
    });
  });
}
