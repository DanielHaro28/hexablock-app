import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-60', () {
    test('should_undo_every_turn_back_to_the_start_when_unlimited', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerPlayed(2)
          .givenThePlayerUndid()
          .givenThePlayerUndid();

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheGameIsAtTheStart()
        ..thenNothingCanBeUndone();
    });

    test('should_count_the_turns_that_can_be_undone_when_unlimited', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerPlayed(2);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert: two are left to undo, not the limit (DIS-16)
      undo.thenTheUndoStepsAre(2);
    });

    test('should_undo_only_the_last_turn_when_the_limit_is_one', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenUndoIsLimitedTo(1)
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheGameIsTheOneAfterMove(1)
        ..thenNothingCanBeUndone();
    });

    test('should_not_redo_when_the_history_does_not_allow_it', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenUndoIsLimitedTo(1)
          .givenThePlayerPlayed(0)
          .givenThePlayerUndid();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert
      undo
        ..thenNothingCanBeRedone()
        ..thenTheStateIsUnchanged();
    });

    test('should_redo_the_turns_in_order_when_redo_is_allowed', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid()
          .givenThePlayerUndid()
          .givenThePlayerRedid();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert
      undo
        ..thenTheGameIsTheOneAfterMove(2)
        ..thenNothingCanBeRedone()
        ..thenATurnCanBeUndone();
    });
  });

  group('RN-COM-61', () {
    test('should_restore_the_board_score_and_generator_when_undone', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenTheGameDrawsItsPieces()
          .givenUndoIsLimitedTo(1)
          .givenThePlayerPlayed(0);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheGameIsAtTheStart()
        ..thenTheScoreIs(0)
        ..thenTheGeneratorIsTheStartingOne();
    });

    test('should_draw_the_same_piece_again_when_replayed_after_undo', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenTheGameDrawsItsPieces()
          .givenUndoIsLimitedTo(1)
          .givenThePlayerPlayed(0)
          .givenThePlayerUndid();

      // Act
      await undo.whenThePlayerPlays(0);

      // Assert
      undo.thenTheGameEqualsTheOneAfterMove(1);
    });
  });

  group('RN-COM-62', () {
    test(
      'should_discard_what_could_be_redone_when_a_new_move_is_made',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenRedoIsAllowed()
            .givenThePlayerPlayed(0)
            .givenThePlayerUndid();

        // Act
        await undo.whenThePlayerPlays(1);

        // Assert
        undo
          ..thenNothingCanBeRedone()
          ..thenTheCellIsEmpty(0);
      },
    );
  });

  group('RN-COM-63', () {
    const lost = GameOverPhase();
    const won = VictoryPhase(canContinue: false);
    const playing = PlayingPhase();

    test('should_count_no_steps_when_the_game_was_lost', () async {
      // Arrange: the only cell, so its move is a defeat
      final undo = UndoTestApi().givenAGameOf(1).givenThePlayerPlayed(0);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert: the badge has nothing to count (DIS-16)
      undo.thenTheUndoStepsAre(0);
    });

    test('should_not_undo_when_the_game_was_lost', () async {
      // Arrange: the only cell, so its move is a defeat
      final undo = UndoTestApi()
          .givenAGameOf(1)
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenThePhaseIs(lost)
        ..thenNothingCanBeUndone()
        ..thenTheStateIsUnchanged();
    });

    test('should_not_undo_when_the_game_was_won', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenEveryMoveWins()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0);

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenThePhaseIs(won)
        ..thenNothingCanBeUndone()
        ..thenTheStateIsUnchanged();
    });

    test(
      'should_undo_the_winning_turn_when_playing_on_after_victory',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenUndoIsLimitedTo(1)
            .givenThePlayerPlayed(0)
            .givenThePlayerContinued();

        // Act
        await undo.whenThePlayerUndoes();

        // Assert
        undo
          ..thenTheGameIsAtTheStart()
          ..thenThePhaseIs(playing);
      },
    );
  });

  group('RN-COM-21', () {
    test('should_not_record_a_move_when_it_is_rejected', () async {
      // Arrange
      final undo = UndoTestApi().givenUndoIsLimitedTo(1);

      // Act
      await undo.whenThePlayerPlaysOffTheBoard();

      // Assert
      undo.thenNothingCanBeUndone();
    });
  });

  group('D-32', () {
    test(
      'should_keep_the_turn_when_undo_is_called_from_a_sync_listener',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenAListenerThatUndoes()
            .givenThePlayerPlayed(0);

        // Act
        await undo.whenThePlayerPlays(1);

        // Assert
        undo
          ..thenTheListenerWasRefusedEveryTime()
          ..thenTheGameIsTheOneAfterMove(2)
          ..thenTheSaveUndoesTo([0, 1]);
      },
    );

    test(
      'should_keep_the_turn_when_redo_is_called_from_a_sync_listener',
      () async {
        // Arrange
        final undo = UndoTestApi()
            .givenRedoIsAllowed()
            .givenAListenerThatRedoes()
            .givenThePlayerPlayed(0)
            .givenThePlayerUndid()
            .givenThePlayerPaused();

        // Act: resuming publishes PhaseChanged when the phase allows redo
        await undo.whenThePlayerResumes();

        // Assert
        undo
          ..thenTheListenerWasRefusedEveryTime()
          ..thenATurnCanBeRedone();
      },
    );
  });

  group('D-31', () {
    test('should_not_undo_when_the_game_is_paused', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid()
          .givenThePlayerPaused();

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenNothingCanBeUndone()
        ..thenTheStateIsUnchanged();
    });

    test('should_not_redo_when_the_game_is_paused', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid()
          .givenThePlayerPaused();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert
      undo
        ..thenNothingCanBeRedone()
        ..thenTheStateIsUnchanged();
    });

    test('should_do_nothing_when_there_is_no_turn_to_undo', () async {
      // Arrange
      final undo = UndoTestApi().givenRedoIsAllowed();

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo
        ..thenTheGameIsAtTheStart()
        ..thenNothingWasPublished();
    });

    test('should_do_nothing_when_there_is_no_turn_to_redo', () async {
      // Arrange
      final undo = UndoTestApi().givenRedoIsAllowed();

      // Act
      await undo.whenThePlayerRedoes();

      // Assert
      undo
        ..thenTheGameIsAtTheStart()
        ..thenNothingWasPublished();
    });

    test('should_keep_the_limit_when_more_turns_are_played', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenUndoIsLimitedTo(2)
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerPlayed(2)
          .givenThePlayerUndid()
          .givenThePlayerUndid();

      // Act
      await undo.whenThePlayerUndoes();

      // Assert
      undo.thenTheGameIsTheOneAfterMove(1);
    });

    test('should_throw_when_the_limit_is_below_one', () async {
      // Arrange
      final undo = UndoTestApi().givenUndoIsLimitedTo(0);

      // Act
      await undo.whenTheHistoryIsCreated();

      // Assert
      undo.thenTheHistoryIsRefused();
    });

    test('should_forget_every_turn_when_the_engine_is_closed', () async {
      // Arrange
      final undo = UndoTestApi()
          .givenRedoIsAllowed()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerUndid();

      // Act
      await undo.whenTheEngineIsClosed();

      // Assert
      undo
        ..thenNothingCanBeUndone()
        ..thenNothingCanBeRedone();
    });
  });
}
