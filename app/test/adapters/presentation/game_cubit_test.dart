import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/game_cubit_test_api.dart';

void main() {
  group('RN-COM-35', () {
    test('should_stay_when_removal_is_not_confirmed', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheSavedGameCannotBeWritten()
          .givenTheGameStarted()
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerLeaves();

      // Assert
      screen
        ..thenTheScreenStays()
        ..thenTheFailureShownIs(const PersistenceFailure());
    });
  });

  group('ARQ-A-08', () {
    test('should_be_loading_when_created', () async {
      // Arrange
      final screen = GameCubitTestApi();

      // Act
      await screen.whenTheScreenIsCreated();

      // Assert
      screen.thenTheGameIsLoading();
    });

    test('should_show_the_new_game_when_it_starts', () async {
      // Arrange
      final screen = GameCubitTestApi();

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen.thenTheNewGameIsShown();
    });

    test('should_show_the_failure_when_the_game_does_not_start', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheGameCannotStart();

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen.thenTheGameDidNotStart(const PersistenceFailure());
    });

    test('should_ignore_a_move_when_the_game_has_not_started', () async {
      // Arrange
      final screen = GameCubitTestApi();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenTheGameIsLoading();
    });
  });

  group('RN-COM-20', () {
    test(
      'should_show_the_new_state_and_its_events_when_the_move_is_played',
      () async {
        // Arrange
        final screen = GameCubitTestApi().givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheCellIsTaken(0)
          ..thenTheGameGoesOn()
          ..thenTheEventsOfTheMoveAreShown()
          ..thenNoRejectionIsShown();
      },
    );
  });

  group('POD-02', () {
    test('should_play_the_variant_move_when_using_a_rescue_power', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerUsesTheRescuePower(0);

      // Assert
      screen
        ..thenTheRescuePowerWasAppliedTo(0)
        ..thenTheGameGoesOn();
    });

    test('should_show_the_final_score_when_ending_rescue', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerEndsRescue();

      // Assert
      screen.thenTheGameIsOver();
    });

    test(
      'should_show_cannot_pay_failure_when_the_power_cannot_be_paid_for',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenAGameOf(2)
            .givenRescuePowers()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0)
            .givenThePlayerUsedTheRescuePower(0)
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenThePlayerUsesTheRescuePower(0);

        // Assert
        screen
          ..thenCannotPayFailureIsShown()
          ..thenTheCellIsTaken(0);
      },
    );
  });

  group('RN-POD-22', () {
    test('should_pause_rescue_when_the_app_goes_to_the_background', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenEveryTurnScores(1)
          .givenTheGameKeepsARecord()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerPauses();

      // Assert
      screen
        ..thenRescueIsPaused()
        ..thenNoRecordIsSaved();
    });

    test('should_offer_rescue_again_when_the_player_resumes', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerResumes();

      // Assert
      screen.thenTheGameOffersRescue();
    });
  });

  group('RN-COM-31', () {
    test(
      'should_show_the_game_over_phase_when_the_move_ends_the_game',
      () async {
        // Arrange: the board has three cells, so filling the last one leaves
        // no move
        final screen = GameCubitTestApi()
            .givenAGameOf(3)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0)
            .givenThePlayerPlayed(1);

        // Act
        await screen.whenThePlayerPlays(2);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenTheBoardIsFull();
      },
    );
  });

  group('RN-COM-21', () {
    test(
      'should_keep_the_state_and_show_the_reason_when_the_move_is_rejected',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheMoveIsRejectedBecauseTheCellIsTaken(0)
          ..thenTheCellIsTaken(0);
      },
    );
  });

  group('RNF-35', () {
    test(
      'should_keep_the_game_and_show_the_failure_when_the_move_use_case_fails',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenPlayingAMoveFails()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheFailureShownIs(const PersistenceFailure())
          ..thenNoCellIsTaken()
          ..thenTheGameGoesOn();
      },
    );

    test('should_start_the_game_and_show_the_failure_when_the_record_is_unreadable', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheRecordCannotBeRead();

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen
        ..thenTheGameGoesOn()
        ..thenNoCellIsTaken()
        ..thenTheFailureShownIs(const PersistenceFailure())
        ..thenNoRecordIsShown();
    });

    test(
      'should_end_the_game_and_show_the_failure_when_the_record_is_unsaved',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheRecord(10)
            .givenTheRecordCannotBeSaved()
            .givenAGameOf(1)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenTheFailureShownIs(const PersistenceFailure())
          ..thenTheRecordShownIs(10);
      },
    );
  });

  group('D-138', () {
    test('should_show_a_valid_preview_when_the_move_would_be_played', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheGameStarted();

      // Act
      await screen.whenThePlayerPreviews(0);

      // Assert
      screen
        ..thenThePreviewFits(0)
        ..thenNoCellIsTaken()
        ..thenTheGameGoesOn();
    });

    test(
      'should_show_the_reason_in_the_preview_when_the_move_would_be_rejected',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenThePlayerPreviews(0);

        // Assert
        screen
          ..thenThePreviewDoesNotFitBecauseTheCellIsTaken(0)
          ..thenNoEventIsShown();
      },
    );

    test('should_remove_the_preview_when_it_is_cleared', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerIsPreviewing(0);

      // Act
      await screen.whenThePreviewIsCleared();

      // Assert
      screen
        ..thenThereIsNoPreview()
        ..thenNoCellIsTaken();
    });

    test('should_remove_the_preview_when_the_move_is_played', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerIsPreviewing(0);

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenThereIsNoPreview()
        ..thenTheCellIsTaken(0);
    });

    test(
      'should_drop_the_answer_of_a_preview_when_it_was_cleared_first',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenAPreviewIsOnItsWay(0);

        // Act
        await screen.whenThePreviewIsCleared();

        // Assert
        screen.thenThereIsNoPreview();
      },
    );

    test(
      'should_keep_the_game_and_show_the_failure_when_the_check_fails',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenCheckingAMoveFails()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPreviews(0);

        // Assert
        screen
          ..thenTheFailureShownIs(const UnexpectedFailure())
          ..thenThereIsNoPreview()
          ..thenNoCellIsTaken()
          ..thenTheGameGoesOn();
      },
    );

    test(
      'should_show_only_the_last_preview_when_one_overtakes_another',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenAPreviewIsOnItsWay(0);

        // Act
        await screen.whenThePlayerPreviews(1);

        // Assert
        screen.thenOnlyThePreviewOfWasShown(1);
      },
    );

    test(
      'should_drop_the_answer_of_a_preview_when_a_move_overtakes_it',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenAPreviewIsOnItsWay(1);

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenNoPreviewWasShown()
          ..thenThereIsNoPreview()
          ..thenTheCellIsTaken(0);
      },
    );

    test(
      'should_check_against_the_new_board_when_previewing_right_after_a_move',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameStarted()
            .givenAMoveIsOnItsWay(0);

        // Act
        await screen.whenThePlayerPreviews(0);

        // Assert
        screen
          ..thenTheCellIsTaken(0)
          ..thenThePreviewDoesNotFitBecauseTheCellIsTaken(0);
      },
    );

    test('should_keep_the_reason_of_the_rejected_move_when_clearing_without_a_preview', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePreviewIsCleared();

      // Assert
      screen.thenTheMoveIsRejectedBecauseTheCellIsTaken(0);
    });

    test('should_ignore_a_preview_when_the_game_has_not_started', () async {
      // Arrange
      final screen = GameCubitTestApi();

      // Act
      await screen.whenThePlayerPreviews(0);

      // Assert
      screen.thenTheGameIsLoading();
    });

    test(
      'should_show_the_last_turn_when_the_record_is_still_being_saved',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameKeepsARecord()
            .givenAGameOf(1)
            .givenSavingTheRecordWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenNoRecordIsShown();
      },
    );

    test('should_keep_the_preview_when_the_record_is_shown_after_it', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameKeepsARecord()
          .givenAGameOf(2)
          .givenEveryTurnScores(40)
          .givenEveryMoveWins()
          .givenSavingTheRecordWaits()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerIsPreviewing(1);

      // Act
      await screen.whenTheRecordIsSaved();

      // Assert
      screen
        ..thenTheRecordShownIs(40)
        ..thenThePreviewIsOf(1);
    });
  });

  group('RN-COM-60', () {
    test('should_show_no_undo_button_when_the_game_cannot_undo', () async {
      // Arrange: like Hexa Lines (D-33)
      final game = GameCubitTestApi();

      // Act
      await game.whenTheGameStarts();

      // Assert
      game.thenThereIsNoUndoButton();
    });

    test('should_enable_undo_when_the_player_played_a_move', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheGameCanUndoOneTurn()
          .givenTheGameStarted();

      // Act
      await game.whenThePlayerPlays(1);

      // Assert
      game.thenUndoIsAvailable();
    });

    test(
      'should_show_the_board_before_the_move_when_the_player_undoes',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameCanUndoOneTurn()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1);

        // Act
        await game.whenThePlayerUndoes();

        // Assert
        game.thenNoCellIsTaken();
      },
    );
  });

  group('RN-HF-80', () {
    test(
      'should_enable_redo_and_count_the_steps_when_the_player_undoes',
      () async {
        // Arrange: two turns played
        final game = GameCubitTestApi()
            .givenTheGameCanUndoAndRedo()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0)
            .givenThePlayerPlayed(1);

        // Act
        await game.whenThePlayerUndoes();

        // Assert: one step is left to undo and one to redo (DIS-16)
        game
          ..thenUndoIsAvailable()
          ..thenTheUndoStepsAre(1)
          ..thenRedoIsAvailable();
      },
    );

    test(
      'should_show_the_board_after_the_move_when_the_player_redoes',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameCanUndoAndRedo()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1)
            .givenThePlayerUndid();

        // Act
        await game.whenThePlayerRedoes();

        // Assert
        game
          ..thenTheCellIsTaken(1)
          ..thenRedoIsDisabled();
      },
    );

    test('should_disable_redo_when_nothing_was_undone', () async {
      // Arrange
      final game = GameCubitTestApi().givenTheGameCanUndoAndRedo();

      // Act
      await game.whenTheGameStarts();

      // Assert
      game
        ..thenUndoIsDisabled()
        ..thenRedoIsDisabled()
        ..thenTheUndoStepsAre(0);
    });
  });

  group('RN-HM-81', () {
    test('should_disable_undo_when_the_game_has_just_started', () async {
      // Arrange
      final game = GameCubitTestApi().givenTheGameCanUndoOneTurn();

      // Act
      await game.whenTheGameStarts();

      // Assert
      game.thenUndoIsDisabled();
    });

    test('should_disable_undo_when_the_last_move_was_just_undone', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheGameCanUndoOneTurn()
          .givenTheGameStarted()
          .givenThePlayerPlayed(1);

      // Act
      await game.whenThePlayerUndoes();

      // Assert
      game.thenUndoIsDisabled();
    });

    test(
      'should_show_the_failure_when_the_player_undoes_with_nothing_to_undo',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameCanUndoOneTurn()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1)
            .givenThePlayerUndid();

        // Act
        await game.whenThePlayerUndoes();

        // Assert: the game stays as it is (RNF-35)
        game
          ..thenTheFailureShownIs(
            const RuleFailure(UndoMoveUseCase.nothingToUndo),
          )
          ..thenNoCellIsTaken();
      },
    );
    test(
      'should_undo_once_and_show_no_failure_when_undo_is_tapped_twice',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameCanUndoOneTurn()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1);

        // Act
        await game.whenThePlayerUndoesTwiceInARow();

        // Assert: the second tap is ignored, not answered with a failure
        game
          ..thenNoCellIsTaken()
          ..thenNoFailureIsShown()
          ..thenUndoIsDisabled();
      },
    );
  });

  group('RN-HM-51', () {
    test(
      'should_go_on_once_and_show_no_failure_when_keep_playing_is_tapped_twice',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await game.whenThePlayerKeepsPlayingTwiceInARow();

        // Assert
        game
          ..thenTheGameGoesOn()
          ..thenNoFailureIsShown();
      },
    );

    test(
      'should_play_again_when_the_player_keeps_playing_after_the_victory',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await game.whenThePlayerKeepsPlaying();

        // Assert
        game.thenTheGameGoesOn();
      },
    );

    test(
      'should_show_a_new_game_when_the_player_asks_for_one_after_the_victory',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await game.whenThePlayerStartsANewGame();

        // Assert
        game.thenTheNewGameIsShown();
      },
    );

    test(
      'should_show_the_failure_when_the_player_keeps_playing_without_a_victory',
      () async {
        // Arrange
        final game = GameCubitTestApi().givenTheGameStarted();

        // Act
        await game.whenThePlayerKeepsPlaying();

        // Assert
        game.thenTheFailureShownIs(
          const RuleFailure(ContinuePlayingUseCase.cannotContinue),
        );
      },
    );
  });

  group('RN-HM-83', () {
    test('should_disable_undo_when_the_victory_waits_for_the_choice', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheGameCanUndoOneTurn()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTheGameStarted();

      // Act: the winning move
      await game.whenThePlayerPlays(0);

      // Assert: the player chooses first
      game.thenUndoIsDisabled();
    });

    test(
      'should_let_the_player_undo_the_winning_move_when_they_keep_playing',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameCanUndoOneTurn()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await game.whenThePlayerKeepsPlaying();

        // Assert (D-115)
        game.thenUndoIsAvailable();
      },
    );
  });

  group('RN-COM-33 (D-243)', () {
    test(
      'should_allow_the_owner_back_when_the_same_account_signs_in',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheOwnerSignsIn()
            .givenTheGameStarted()
            .givenThePlayerPaused()
            .givenTheOwnerSignsIn();

        // Act
        await game.whenReturningFromAccount();

        // Assert
        game.thenCanReturn(true);
      },
    );

    test('should_deny_return_when_a_different_account_signs_in', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheOwnerSignsIn()
          .givenTheGameStarted()
          .givenThePlayerPaused()
          .givenAnotherPlayerSignsIn();

      // Act
      await game.whenReturningFromAccount();

      // Assert
      game.thenCanReturn(false);
    });

    test(
      'should_keep_the_paused_game_when_another_player_requests_a_replacement',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1)
            .givenThePlayerPaused()
            .givenAnotherPlayerSignsIn();

        // Act
        await game.whenThePlayerStartsANewGame();

        // Assert
        game
          ..thenTheCellIsTaken(1)
          ..thenTheGameIsPaused()
          ..thenTheGameIsSaved();
      },
    );
  });

  group('RN-HM-51 (new game)', () {
    test('should_start_no_new_game_when_the_screen_offers_none', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheScreenOffersNoNewGame()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerStartsANewGame();

      // Assert: the same game, with its move
      game
        ..thenNoNewGameWasStarted()
        ..thenTheCellIsTaken(0);
    });

    test('should_start_only_one_new_game_when_the_player_taps_twice', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerAsksForTwoNewGamesAtOnce();

      // Assert
      game
        ..thenOnlyOneNewGameWasStarted()
        ..thenTheNewGameIsShown();
    });

    test(
      'should_show_the_new_game_when_a_move_of_the_old_one_answers_late',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenMovesAnswerLate()
            .givenTheGameStarted()
            .givenAMoveIsOnItsWay(1);

        // Act
        await game.whenThePlayerStartsANewGameBeforeTheMoveAnswers();

        // Assert: the answer of the old game is not shown over the new one
        game.thenTheNewGameIsShown();
      },
    );

    test('should_stay_in_the_game_when_the_new_game_cannot_start', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenNewGamesCannotStart()
          .givenTheGameStarted()
          .givenThePlayerPlayed(1);

      // Act
      await game.whenThePlayerStartsANewGame();

      // Assert (RNF-35)
      game
        ..thenTheFailureShownIs(const PersistenceFailure())
        ..thenTheCellIsTaken(1);
    });
  });

  group('RN-HM-70', () {
    test(
      'should_save_the_record_when_the_player_leaves_a_game_for_a_new_one',
      () async {
        // Arrange: the game goes on with 5 points
        final game = GameCubitTestApi()
            .givenEveryTurnScores(5)
            .givenTheGameKeepsARecord()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await game.whenThePlayerStartsANewGame();

        // Assert
        game.thenTheSavedRecordIs(5);
      },
    );

    test('should_save_the_record_when_a_new_game_follows_a_victory_that_lets_go_on', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenEveryTurnScores(5)
          .givenEveryMoveWins(canKeepPlaying: true)
          .givenTheGameKeepsARecord()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerStartsANewGame();

      // Assert
      game.thenTheSavedRecordIs(5);
    });

    test('should_keep_the_record_shown_when_the_new_game_starts', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenEveryTurnScores(5)
          .givenTheGameKeepsARecord()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerStartsANewGame();

      // Assert
      game.thenTheRecordShownIs(5);
    });
  });

  group('RN-HL-70', () {
    test('should_show_the_saved_record_when_the_game_starts', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheRecord(1240);

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen.thenTheRecordShownIs(1240);
    });

    test('should_show_no_record_when_the_game_was_never_finished', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheGameKeepsARecord();

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen.thenNoRecordIsShown();
    });

    test('should_keep_the_saved_record_when_the_score_goes_past_it', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(10)
          .givenAGameOf(3)
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheScoreIs(40)
        ..thenTheGameGoesOn()
        ..thenTheRecordShownIs(10);
    });

    test('should_keep_the_record_when_the_player_drags_a_move', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(10)
          .givenAGameOf(3)
          .givenTheGameStarted()
          .givenThePlayerIsPreviewing(0);

      // Act
      await screen.whenThePreviewIsCleared();

      // Assert
      screen.thenTheRecordShownIs(10);
    });
  });

  group('RN-HL-71', () {
    test(
      'should_show_and_save_the_new_record_when_the_game_ends_above_it',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheRecord(10)
            .givenAGameOf(1)
            .givenEveryTurnScores(40)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheGameIsOver()
          ..thenTheRecordShownIs(40)
          ..thenTheSavedRecordIs(40);
      },
    );

    test('should_keep_the_record_when_the_game_ends_below_it', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(100)
          .givenAGameOf(1)
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheRecordShownIs(100)
        ..thenTheSavedRecordIsStill(100);
    });

    test('should_save_nothing_when_the_turn_does_not_end_the_game', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameKeepsARecord()
          .givenAGameOf(3)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenNoRecordIsSaved();
    });

    test('should_save_the_record_when_a_victory_ends_the_game', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameKeepsARecord()
          .givenAGameOf(3)
          .givenEveryTurnScores(40)
          .givenEveryMoveWins()
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheRecordShownIs(40)
        ..thenTheSavedRecordIs(40);
    });

    test(
      'should_save_nothing_when_the_player_may_keep_playing_after_winning',
      () async {
        // Arrange: the record is kept when the game ends for good (D-112)
        final screen = GameCubitTestApi()
            .givenTheGameKeepsARecord()
            .givenAGameOf(3)
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen.thenNoRecordIsSaved();
      },
    );
  });

  group('PRG-02', () {
    test('should_say_it_is_a_new_record_when_the_game_ends_above_it', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(10)
          .givenAGameOf(1)
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert: still said once the record shown is the new one.
      screen
        ..thenTheRecordShownIs(40)
        ..thenItIsANewRecord();
    });

    test('should_not_say_it_is_a_new_record_when_it_only_ties', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(40)
          .givenAGameOf(1)
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenItIsNoNewRecord();
    });

    test('should_not_say_it_is_a_new_record_when_it_cannot_be_saved', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecordCannotBeSaved()
          .givenAGameOf(1)
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenItIsNoNewRecord();
    });

    test('should_forget_the_new_record_when_the_player_restarts', () async {
      // Arrange: a game that already ended above the record.
      final screen = GameCubitTestApi()
          .givenTheRecord(10)
          .givenAGameOf(1)
          .givenEveryTurnScores(40)
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerRestarts();

      // Assert
      screen.thenItIsNoNewRecord();
    });
  });

  group('RN-COM-73', () {
    test('should_save_the_level_as_completed_with_its_attempt_when_the_player_'
        'wins_it', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenEveryMoveWins()
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheGameIsWon()
        ..thenTheLevelIsSavedAsCompleted(moves: 1, score: 40)
        ..thenNoFailureIsShown();
    });

    test('should_keep_the_best_attempt_when_the_level_was_completed_better_'
        'before', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheLevelWasCompletedBefore(moves: 1, score: 90)
          .givenEveryMoveWins()
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenTheLevelIsStillCompletedWith(moves: 1, score: 90);
    });

    test('should_keep_the_new_attempt_when_it_beats_the_one_before', () async {
      // Arrange: fewer moves come first (RN-HS-71)
      final screen = GameCubitTestApi()
          .givenTheLevelWasCompletedBefore(moves: 2, score: 90)
          .givenEveryMoveWins()
          .givenEveryTurnScores(40)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenTheLevelIsSavedAsCompleted(moves: 1, score: 40);
    });

    test(
      'should_save_no_level_when_the_victory_lets_the_player_keep_playing',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameIsPlayedByLevels()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen.thenNoLevelIsSaved();
      },
    );

    test('should_save_no_level_when_the_game_is_lost', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenAGameOf(1)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheGameIsOver()
        ..thenNoLevelIsSaved();
    });

    test('should_save_no_level_when_the_turn_does_not_end_the_game', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen
        ..thenTheGameGoesOn()
        ..thenNoLevelIsSaved();
    });

    test(
      'should_save_no_level_when_the_game_is_not_played_by_levels',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenEveryMoveWins()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheGameIsWon()
          ..thenNoLevelIsSaved();
      },
    );
  });

  group('RN-COM-31', () {
    test('should_show_the_game_paused_when_the_player_pauses', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerPauses();

      // Assert
      screen
        ..thenTheGameIsPaused()
        ..thenTheGameIsSaved();
    });

    test('should_play_again_when_the_player_resumes', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerResumes();

      // Assert
      screen.thenTheGameGoesOn();
    });

    test('should_stay_paused_when_the_game_cannot_be_written', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheSavedGameCannotBeWritten()
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPauses();

      // Assert
      screen
        ..thenTheGameIsPaused()
        ..thenTheFailureShownIs(const PersistenceFailure());
    });

    test('should_start_a_new_game_when_the_player_restarts', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerRestarts();

      // Assert
      screen.thenTheNewGameIsShown();
    });
  });

  group('RN-COM-32', () {
    test('should_start_paused_when_the_pause_comes_while_starting', () async {
      // Arrange: the app goes to the background before the game shows
      final screen = GameCubitTestApi().givenTheGameIsStarting();

      // Act
      await screen.whenThePlayerPauses();

      // Assert
      screen.thenTheGameIsPaused();
    });
  });

  group('D-259', () {
    test(
      'should_say_it_did_not_restart_when_the_new_game_cannot_start',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenNewGamesCannotStart()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0)
            .givenThePlayerPaused();

        // Act
        await screen.whenThePlayerRestarts();

        // Assert: the game it had stays, paused.
        screen
          ..thenTheRestartFailed()
          ..thenTheGameIsPaused()
          ..thenTheCellIsTaken(0);
      },
    );
  });

  group('D-258', () {
    test('should_say_the_record_is_unknown_when_it_cannot_be_read', () async {
      // Arrange
      final screen = GameCubitTestApi().givenTheRecordCannotBeRead();

      // Act
      await screen.whenTheGameStarts();

      // Assert
      screen
        ..thenTheRecordIsUnknown()
        ..thenNoRecordIsShown();
    });

    test(
      'should_promise_no_new_record_when_the_game_ends_over_an_unread_record',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheRecordCannotBeRead()
            .givenAGameOf(1)
            .givenEveryTurnScores(40)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert: the save tells the record the device keeps.
        screen
          ..thenItIsNoNewRecord()
          ..thenTheRecordIsKnown();
      },
    );
  });

  group('D-125', () {
    test('should_restart_the_same_level_when_the_game_has_levels', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsAtLevel('level-2')
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerRestarts();

      // Assert
      screen
        ..thenTheGameIsAtLevel('level-2')
        ..thenNoCellIsTaken();
    });
  });

  group('RN-COM-35', () {
    test('should_save_nothing_when_a_pause_comes_after_leaving', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused()
          .givenThePlayerLeft();

      // Act: the app goes to the background while the screen closes
      await screen.whenThePlayerPauses();

      // Assert
      screen.thenThereIsNoSavedGame();
    });
  });

  group('RN-HL-71', () {
    test('should_keep_the_record_when_the_player_leaves', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameKeepsARecord()
          .givenEveryTurnScores(40)
          .givenTheGameStarted()
          .givenThePlayerPlayed(0)
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerLeaves();

      // Assert
      screen
        ..thenTheScreenCanBeLeft()
        ..thenTheSavedRecordIs(40)
        ..thenThereIsNoSavedGame();
    });
  });

  group('RN-COM-32', () {
    test('should_pause_the_new_game_when_hidden_while_restarting', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPaused();

      // Act
      await screen.whenTheAppIsHiddenWhileRestarting();

      // Assert
      screen.thenTheGameIsPaused();
    });
  });

  group('D-216', () {
    test('should_stay_paused_when_resumed_while_leaving', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenSavingTheRecordWaits()
          .givenTheGameStarted()
          .givenThePlayerPaused()
          .givenThePlayerIsLeaving();

      // Act
      await screen.whenThePlayerResumesBeforeTheRecordIsSaved();

      // Assert
      screen
        ..thenTheGameIsPaused()
        ..thenThereIsNoSavedGame();
    });

    test('should_start_no_game_when_restarted_while_leaving', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenSavingTheRecordWaits()
          .givenTheGameStarted()
          .givenThePlayerPaused()
          .givenThePlayerIsLeaving();

      // Act
      await screen.whenThePlayerRestartsBeforeTheRecordIsSaved();

      // Assert
      screen
        ..thenTheGameWasNotReplaced()
        ..thenThereIsNoSavedGame();
    });

    test('should_stay_when_asked_to_leave_while_restarting', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerLeavesWhileRestarting();

      // Assert
      screen
        ..thenTheScreenStays()
        ..thenTheGameGoesOn();
    });

    test('should_stay_when_the_record_cannot_be_saved', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecordCannotBeSaved()
          .givenTheGameStarted()
          .givenThePlayerPaused();

      // Act
      await screen.whenThePlayerLeaves();

      // Assert
      screen
        ..thenTheScreenStays()
        ..thenTheFailureShownIs(const PersistenceFailure())
        ..thenTheGameIsSaved();
    });

    test('should_warn_again_when_the_player_resumed_in_between', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecordCannotBeSaved()
          .givenTheGameStarted()
          .givenThePlayerPaused()
          .givenThePlayerTriedToLeave()
          .givenThePlayerResumed();

      // Act
      await screen.whenThePlayerLeaves();

      // Assert
      screen
        ..thenTheScreenStays()
        ..thenTheGameIsPaused();
    });

    test('should_leave_when_the_player_insists_after_the_warning', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecordCannotBeSaved()
          .givenTheGameStarted()
          .givenThePlayerPaused()
          .givenThePlayerTriedToLeave();

      // Act
      await screen.whenThePlayerLeaves();

      // Assert
      screen
        ..thenTheScreenCanBeLeft()
        ..thenThereIsNoSavedGame();
    });
  });

  group('RN-COM-116', () {
    test('should_keep_the_ranked_record_when_replacing_a_saved_game_that_used_powers', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenRescuePowers()
          .givenTheRecord(7500)
          .givenAGameWasSavedWith(score: 9000, powersUsed: 1);

      // Act
      await game.whenTheGameStarts();

      // Assert
      game.thenTheSavedRecordsAre(overall: 9000, ranked: 7500);
    });

    test('should_keep_a_level_without_a_ranked_attempt_when_winning_after_using_a_power', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenEveryMoveWins()
          .givenRescuePowers()
          .givenAGameWasSavedWith(score: 0, powersUsed: 1)
          .givenTheSavedGameContinues()
          .givenTheGameStarted()
          .givenThePlayerResumed();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game.thenTheCompletedLevelIsUnranked();
    });
  });

  group('D-221', () {
    test(
      'should_keep_the_record_of_the_saved_game_when_a_new_one_starts',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheRecord(100)
            .givenAGameWasSavedWith(score: 250);

        // Act
        await game.whenTheGameStarts();

        // Assert
        game
          ..thenTheSavedRecordIs(250)
          ..thenTheRecordShownIs(250)
          ..thenAFreshGameIsPlayed();
      },
    );

    test(
      'should_leave_the_record_when_the_saved_game_did_not_beat_it',
      () async {
        // Arrange
        final game = GameCubitTestApi()
            .givenTheRecord(100)
            .givenAGameWasSavedWith(score: 40);

        // Act
        await game.whenTheGameStarts();

        // Assert
        game.thenTheSavedRecordIsStill(100);
      },
    );
  });

  group('RN-COM-73 · record or levels', () {
    test(
      'should_refuse_a_game_that_keeps_both_a_record_and_its_levels',
      () async {
        // Arrange: both would be saved for the same game, in two shapes
        final screen = GameCubitTestApi()
            .givenTheGameKeepsARecord()
            .givenTheGameIsPlayedByLevels();

        // Act
        await screen.whenTheScreenTriesToBeCreated();

        // Assert
        screen.thenTheScreenRefusesIt();
      },
    );
  });

  group('RNF-35 (level)', () {
    test(
      'should_show_the_failure_and_keep_the_victory_when_the_level_cannot_be_'
      'saved',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheLevelCannotBeSaved()
            .givenEveryMoveWins()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheGameIsWon()
          ..thenTheFailureShownIs(const PersistenceFailure())
          ..thenNoLevelIsSaved();
      },
    );
  });

  group('RNF-35 (level) · late save', () {
    test('should_show_no_failure_on_the_new_game_when_the_won_level_is_not_'
        'saved_after_it_started', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheLevelCannotBeSaved()
          .givenSavingTheLevelWaits()
          .givenEveryMoveWins()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerStartsANewGameBeforeTheLevelIsSaved();

      // Assert
      screen
        ..thenTheGameGoesOn()
        ..thenNoFailureIsShown();
    });

    test('should_show_nothing_when_the_won_level_is_not_saved_after_the_screen_'
        'closed', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheLevelCannotBeSaved()
          .givenSavingTheLevelWaits()
          .givenEveryMoveWins()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenTheScreenClosesBeforeTheLevelIsSaved();

      // Assert
      screen.thenNoFailureWasEverShown();
    });

    test('should_save_the_won_level_when_the_screen_closes_first', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenSavingTheLevelWaits()
          .givenEveryMoveWins()
          .givenEveryTurnScores(40)
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenTheScreenClosesBeforeTheLevelIsSaved();

      // Assert
      screen.thenTheLevelIsSavedAsCompleted(moves: 1, score: 40);
    });
  });

  group('D-221 · edges', () {
    test('should_start_the_new_game_when_the_record_cannot_be_saved', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheRecordCannotBeSaved()
          .givenAGameWasSavedWith(score: 250);

      // Act
      await game.whenTheGameStarts();

      // Assert
      game.thenTheFailureShownIs(const PersistenceFailure());
    });

    test('should_pause_the_new_game_when_hidden_while_starting', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheRecord(100)
          .givenAGameWasSavedWith(score: 250);

      // Act
      await game.whenTheAppIsHiddenWhileStarting();

      // Assert
      game.thenAFreshGameIsPaused();
    });

    test('should_keep_the_saved_game_when_closed_while_starting', () async {
      // Arrange
      final game = GameCubitTestApi()
          .givenTheRecord(100)
          .givenAGameWasSavedWith(score: 250);

      // Act
      await game.whenTheScreenClosesWhileStarting();

      // Assert
      game.thenTheSavedGameStillHas(250);
    });
  });

  group('T-32 · encapsulated session lifecycle', () {
    test('should_close_replaced_session_once_when_restarting', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerRestarts();

      // Assert
      screen
        ..thenOnlyOneNewGameWasStarted()
        ..thenEachReplacedSessionWasClosedOnce();
    });

    test('should_pause_after_pending_turn_when_paused_mid_turn', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenRescuePowers()
          .givenMovesAnswerLate()
          .givenTheGameStarted()
          .givenAMoveIsOnItsWay(0);

      // Act
      await screen.whenThePlayerPausesWhileMoveIsOnItsWay();

      // Assert
      screen.thenTheGameIsPaused();
    });

    test('should_keep_session_and_owner_when_restart_fails', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheRecord(100)
          .givenNewGamesCannotStart()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerRestarts();

      // Assert
      screen
        ..thenTheRestartFailed()
        ..thenTheCellIsTaken(0)
        ..thenTheGameGoesOn()
        ..thenTheScreenCanStillPause(true);
    });

    test('should_end_rescue_via_use_case_and_close_once_when_leaving_during_rescue', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerEndsRescueAndLeaves();

      // Assert
      screen
        ..thenTheScreenCanBeLeft()
        ..thenEachReplacedSessionWasClosedOnce();
    });

    test(
      'should_not_replay_events_when_progress_receipt_updates_screen',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheRecord(10)
            .givenSavingTheRecordWaits()
            .givenEveryTurnScores(50)
            .givenEveryMoveWins(canKeepPlaying: false)
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen.thenEventsWereEmittedAtMostOnce();
      },
    );

    test(
      'should_keep_undo_disabled_when_pause_succeeds_after_playing',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheGameCanUndoOneTurn()
            .givenTheGameStarted()
            .givenThePlayerPlayed(1);

        // Act
        await screen.whenThePlayerPauses();

        // Assert
        screen
          ..thenTheGameIsPaused()
          ..thenUndoIsDisabled();
      },
    );

    test(
      'should_resume_after_pending_pause_finishes_when_resumed_mid_pause',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenPauseWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPausesAndResumesWhileSaving();

        // Assert
        screen.thenTheGameGoesOn();
      },
    );

    test('should_resume_paused_game_after_pause_write_failure', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheSavedGameCannotBeWritten()
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPausesThenResumes();

      // Assert
      screen.thenTheGameGoesOn();
    });

    test('should_resume_paused_rescue_after_pause_write_failure', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenRescuePowers()
          .givenTheSavedGameCannotBeWritten()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenThePlayerPausesThenResumes();

      // Assert
      screen.thenTheGameOffersRescue();
    });

    test(
      'should_wait_for_pending_end_rescue_and_close_once_when_leaving_early',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenAGameOf(1)
            .givenRescuePowers()
            .givenEndRescueWaits()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenThePlayerEndsRescueAndLeavesWhilePending();

        // Assert
        screen
          ..thenTheScreenCanBeLeft()
          ..thenCloseWasCalledOnce()
          ..thenEachReplacedSessionWasClosedOnce();
      },
    );
  });

  group('T-38', () {
    test('should_emit_events_when_a_move_is_played', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(2)
          .givenEveryTurnScores(50)
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPlays(0);

      // Assert
      screen.thenEventsWereEmitted();
    });

    test(
      'should_not_replay_events_or_notice_when_record_refreshes_after_game_end',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenAGameOf(1)
            .givenTheRecord(10)
            .givenSavingTheRecordWaits()
            .givenEveryTurnScores(50)
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenTheRecordIsSaved();

        // Assert
        screen
          ..thenTheRecordShownIs(50)
          ..thenNoEventIsShown()
          ..thenNoFailureIsShown()
          ..thenNoRejectionIsShown()
          ..thenNoEventsWereEmittedDuringWhen();
      },
    );

    test('should_not_replay_events_and_keep_best_attempt_when_level_progress_refreshes', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenSavingTheLevelWaits()
          .givenEveryTurnScores(50)
          .givenEveryMoveWins()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenTheLevelIsSaved();

      // Assert
      screen
        ..thenTheBestAttemptIs(moves: 1, score: 50)
        ..thenNoEventIsShown()
        ..thenNoEventsWereEmittedDuringWhen();
    });

    test('should_not_leak_previous_best_attempt_when_late_level_save_completes_after_new_game', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenTheGameIsPlayedByLevels()
          .givenSavingTheLevelWaits()
          .givenEveryTurnScores(50)
          .givenEveryMoveWins()
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenANewGameOpensAndPreviousSaveCompletesBeforePauseResume();

      // Assert
      screen.thenThereIsNoBestAttempt();
    });

    test('should_not_leak_previous_record_when_late_record_save_completes_after_new_game', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenAGameOf(1)
          .givenTheRecord(10)
          .givenSavingTheRecordWaits()
          .givenEveryTurnScores(50)
          .givenTheGameStarted()
          .givenThePlayerPlayed(0);

      // Act
      await screen.whenANewGameOpensAndPreviousSaveCompletesBeforePauseResume();

      // Assert
      screen.thenTheRecordShownIs(10);
    });

    test(
      'should_preserve_unknown_record_state_when_later_emissions_occur',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenTheRecordCannotBeRead()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPlays(0);

        // Assert
        screen
          ..thenTheRecordIsUnknown()
          ..thenNoRecordIsShown();
      },
    );

    test(
      'should_ignore_stale_drag_preview_when_check_move_answers_late',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenCheckingAMoveWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPreviewsAnotherCellBeforeTheFirstAnswers(
          0,
          1,
        );

        // Assert
        screen
          ..thenOnlyThePreviewOfWasShown(1)
          ..thenThePreviewIsOf(1);
      },
    );

    test('should_ignore_stale_drag_preview_when_a_move_is_played_before_it_answers', () async {
      // Arrange
      final screen = GameCubitTestApi()
          .givenCheckingAMoveWaits()
          .givenTheGameStarted();

      // Act
      await screen.whenThePlayerPreviewsAndPlaysBeforeItAnswers(1, 0);

      // Assert
      screen
        ..thenNoPreviewWasShown()
        ..thenThereIsNoPreview()
        ..thenTheCellIsTaken(0);
    });

    test(
      'should_ignore_stale_drag_preview_when_cleared_before_it_answers',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenCheckingAMoveWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerPreviewsAndClearsBeforeItAnswers(0);

        // Assert
        screen
          ..thenNoPreviewWasShown()
          ..thenThereIsNoPreview();
      },
    );

    test(
      'should_defer_pause_until_power_finishes_when_paused_during_a_power',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenAGameOf(1)
            .givenRescuePowers()
            .givenUsingAPowerWaits()
            .givenTheGameStarted()
            .givenThePlayerPlayed(0);

        // Act
        await screen.whenThePlayerPausesWhileUsingTheRescuePower(0);

        // Assert
        screen
          ..thenTheRescuePowerWasAppliedTo(0)
          ..thenTheGameIsPaused();
      },
    );

    test(
      'should_not_replace_session_when_restarted_while_leaving_in_flight',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenLeavingWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenThePlayerRestartsWhileLeavingIsInFlight();

        // Assert
        screen
          ..thenTheGameWasNotReplaced()
          ..thenTheScreenCanBeLeft();
      },
    );

    test(
      'should_not_call_leave_game_when_closed_while_pause_is_in_flight',
      () async {
        // Arrange
        final screen = GameCubitTestApi()
            .givenHandlesCompletion()
            .givenPauseWaits()
            .givenTheGameStarted();

        // Act
        await screen.whenTheScreenClosesWhilePauseIsInFlightOnLeave();

        // Assert
        screen.thenLeaveGameWasNotCalled();
      },
    );
  });
}
