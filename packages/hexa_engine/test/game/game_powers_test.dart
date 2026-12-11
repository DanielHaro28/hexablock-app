import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const rescue = RescuePhase();
  const playing = PlayingPhase();
  const gameOver = GameOverPhase();

  group('RN-POD-03', () {
    test('should_complete_a_turn_when_a_power_keeps_the_board', () async {
      // Arrange
      final game = GameEngineTestApi().givenPowersWithLimit(2);

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheGameHasUsedPowers(1)
        ..thenTheStepsRunAre(['apply', 'resolve', 'afterResolve'])
        ..thenOneTurnWasCommitted();
    });

    test('should_commit_the_turn_when_the_power_changes_the_board', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenPowersWithLimit(2)
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerUsesPower(FakePower.clear);

      // Assert
      game
        ..thenTheMoveIsAccepted()
        ..thenTheCellIsEmpty(0)
        ..thenOneTurnWasCommitted()
        ..thenTheTurnWasCommittedAfterItsEvents();
    });
  });

  group('RN-POD-13', () {
    test('should_publish_the_power_turn_when_external_work_confirms', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenPowersWithLimit(2)
          .givenTheCellIsTaken(0);

      // Act
      await game.whenThePlayerTriesToCommitPower();

      // Assert
      game
        ..thenTheTurnStayedPrivateUntilConfirmation()
        ..thenTheMoveIsAccepted()
        ..thenTheCellIsEmpty(0)
        ..thenOneTurnWasCommitted()
        ..thenTheTurnWasCommittedAfterItsEvents();
    });

    test(
      'should_discard_the_prepared_power_when_external_work_fails',
      () async {
        // Arrange
        final game = GameEngineTestApi()
            .givenPowersWithLimit(2)
            .givenTheCellIsTaken(0);

        // Act
        await game.whenThePlayerTriesToCommitPower(confirms: false);

        // Assert
        game
          ..thenTheTurnStayedPrivateUntilConfirmation()
          ..thenTheCallIsRefused()
          ..thenTheStateIsUnchanged()
          ..thenThePhaseIs(playing)
          ..thenNothingWasPublished()
          ..thenNothingWasCommitted();
      },
    );

    test(
      'should_discard_the_prepared_power_when_should_commit_returns_false',
      () async {
        // Arrange
        final game = GameEngineTestApi()
            .givenPowersWithLimit(2)
            .givenTheCellIsTaken(0);

        // Act
        await game.whenThePlayerTriesToCommitPower(commits: false);

        // Assert
        game
          ..thenTheTurnStayedPrivateUntilConfirmation()
          ..thenTheStateIsUnchanged()
          ..thenThePhaseIs(playing)
          ..thenNothingWasPublished()
          ..thenNothingWasCommitted();
      },
    );

    test(
      'should_publish_a_rejection_when_the_prepared_power_has_no_effect',
      () async {
        // Arrange
        final game = GameEngineTestApi().givenPowersWithLimit(2);

        // Act
        await game.whenThePlayerTriesToCommitPower();

        // Assert
        game
          ..thenTheMoveIsRejectedBecause(const InvalidMove())
          ..thenTheListenersGot(const [MoveRejected<FakeCoord>(InvalidMove())])
          ..thenNothingWasCommitted();
      },
    );
  });

  group('RN-POD-04', () {
    test('should_keep_the_state_when_a_power_would_have_no_effect', () async {
      // Arrange
      final game = GameEngineTestApi().givenPowersWithLimit(2);

      // Act
      await game.whenThePlayerUsesPower(FakePower.clear);

      // Assert
      game
        ..thenTheMoveIsRejectedBecause(const InvalidMove())
        ..thenTheGameHasUsedPowers(0)
        ..thenTheStateIsUnchanged();
    });
  });

  group('E-POD-2', () {
    test('should_reject_a_fourth_power_when_the_limit_is_three', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenPowersWithLimit(3)
          .givenTheCellIsTaken(0)
          .givenThePlayerUsedPower(FakePower.observe)
          .givenThePlayerUsedPower(FakePower.wait)
          .givenThePlayerUsedPower(FakePower.clear);

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsRejectedBecause(const InvalidMove())
        ..thenTheGameHasUsedPowers(3)
        ..thenTheStateIsUnchanged();
    });
  });

  group('RN-POD-20', () {
    test(
      'should_publish_a_final_defeat_when_external_work_declines_rescue',
      () async {
        // Arrange
        final game = GameEngineTestApi()
            .givenAGameOf(1)
            .givenPowersWithLimit(2);

        // Act
        await game.whenThePlayerPlaysWithoutAffordableRescue(0);

        // Assert
        game
          ..thenTheOutcomeIs(const Defeat())
          ..thenThePhaseIs(gameOver)
          ..thenTheLastEventOfThePlayIs(
            const PhaseChanged<FakeCoord>(ResolvingPhase(), gameOver),
          );
      },
    );

    test('should_enter_rescue_when_a_defeat_has_rescue_powers', () async {
      // Arrange
      final game = GameEngineTestApi().givenAGameOf(1).givenPowersWithLimit(2);

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheOutcomeIs(const Defeat(canRescue: true))
        ..thenThePhaseIs(rescue)
        ..thenTheLastEventOfThePlayIs(
          const PhaseChanged<FakeCoord>(ResolvingPhase(), rescue),
        );
    });

    test('should_end_the_game_when_a_defeat_has_no_available_rescue', () async {
      // Arrange
      final game = GameEngineTestApi().givenAGameOf(1).givenPowersWithLimit(0);

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheOutcomeIs(const Defeat())
        ..thenThePhaseIs(gameOver);
    });
  });

  group('RN-POD-21', () {
    test('should_reject_an_ordinary_move_when_in_rescue', () async {
      // Arrange
      final game = GameEngineTestApi().givenTheGameIsInRescue();

      // Act
      await game.whenThePlayerPlays(0);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenTheOnlyEventOfThePlayIsTheRefusal()
        ..thenThePhaseIs(rescue)
        ..thenTheStateIsUnchanged();
    });

    test('should_reject_a_non_rescue_power_when_in_rescue', () async {
      // Arrange
      final game = GameEngineTestApi().givenTheGameIsInRescue();

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenThePhaseIs(rescue)
        ..thenTheStateIsUnchanged();
    });

    test('should_reject_an_unusable_rescue_power_when_in_rescue', () async {
      // Arrange
      final game = GameEngineTestApi().givenTheGameIsInRescue();

      // Act
      await game.whenThePlayerUsesPower(FakePower.clear, cell: 1);

      // Assert
      game
        ..thenTheMoveIsRejectedBecause(const InvalidMove())
        ..thenThePhaseIs(rescue)
        ..thenTheStateIsUnchanged();
    });

    test('should_find_no_reason_when_checking_a_valid_rescue_power', () async {
      // Arrange
      final game = GameEngineTestApi().givenTheGameIsInRescue();

      // Act
      await game.whenThePowerIsChecked(FakePower.clear);

      // Assert
      game
        ..thenTheCheckFindsNothingWrong()
        ..thenTheStateIsUnchanged()
        ..thenNothingWasPublished();
    });

    test('should_report_refusal_when_checking_a_non_rescue_power', () async {
      // Arrange
      final game = GameEngineTestApi().givenTheGameIsInRescue();

      // Act
      await game.whenThePowerIsChecked(FakePower.observe);

      // Assert
      game
        ..thenTheCheckFindsTheGameIsNotAcceptingMoves()
        ..thenNothingWasPublished();
    });

    test(
      'should_resume_play_when_the_rescue_power_reopens_the_board',
      () async {
        // Arrange
        final game = GameEngineTestApi().givenTheGameIsInRescue();

        // Act
        await game.whenThePlayerUsesPower(FakePower.clear);

        // Assert
        game
          ..thenTheOutcomeIs(const Ongoing())
          ..thenThePhaseIs(playing)
          ..thenTheCellIsEmpty(0);
      },
    );

    test(
      'should_stay_in_rescue_when_another_rescue_power_is_available',
      () async {
        // Arrange
        final game = GameEngineTestApi().givenTheGameIsInRescue();

        // Act
        await game.whenThePlayerUsesPower(FakePower.wait);

        // Assert
        game
          ..thenTheOutcomeIs(const Defeat(canRescue: true))
          ..thenThePhaseIs(rescue);
      },
    );

    test(
      'should_end_the_game_when_the_last_rescue_power_fails_to_save_it',
      () async {
        // Arrange
        final game = GameEngineTestApi().givenTheGameIsInRescue(limit: 1);

        // Act
        await game.whenThePlayerUsesPower(FakePower.wait);

        // Assert
        game
          ..thenTheOutcomeIs(const Defeat())
          ..thenThePhaseIs(gameOver);
      },
    );
  });

  group('RN-POD-14', () {
    test('should_reject_a_power_when_the_game_is_paused', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenPowersWithLimit(2)
          .givenThePlayerPaused();

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenTheGameHasUsedPowers(0)
        ..thenTheStateIsUnchanged();
    });

    test('should_reject_a_power_when_the_game_is_over', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenAGameOf(1)
          .givenPowersWithLimit(0)
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenThePhaseIs(gameOver)
        ..thenTheStateIsUnchanged();
    });

    test('should_reject_a_power_when_the_game_is_won', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenPowersWithLimit(2)
          .givenEveryMoveWins()
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerUsesPower(FakePower.observe);

      // Assert
      game
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenTheGameHasUsedPowers(0)
        ..thenTheStateIsUnchanged();
    });
  });

  group('RN-POD-22', () {
    test('should_keep_the_score_when_the_player_ends_rescue', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenAGameOf(1)
          .givenPowersWithLimit(2)
          .givenEveryTurnScores(8)
          .givenThePlayerPlayed(0);

      // Act
      await game.whenThePlayerEndsRescue();

      // Assert
      game
        ..thenThePhaseIs(gameOver)
        ..thenTheScoreIs(8)
        ..thenTheStateIsUnchanged()
        ..thenTheListenersGot(const [
          PhaseChanged<FakeCoord>(rescue, gameOver),
        ]);
    });

    test('should_do_nothing_when_ending_rescue_while_playing', () async {
      // Arrange
      final game = GameEngineTestApi().givenPowersWithLimit(2);

      // Act
      await game.whenThePlayerEndsRescue();

      // Assert
      game
        ..thenThePhaseIs(playing)
        ..thenNothingWasPublished();
    });

    test('should_return_to_rescue_when_resuming_a_paused_rescue', () async {
      // Arrange
      final game = GameEngineTestApi()
          .givenTheGameIsInRescue()
          .givenThePlayerPaused();

      // Act
      await game.whenThePlayerResumes();

      // Assert
      game
        ..thenThePhaseIs(rescue)
        ..thenTheListenersGot(const [
          PhaseChanged<FakeCoord>(PausedPhase(inRescue: true), rescue),
        ]);
    });
  });
}
