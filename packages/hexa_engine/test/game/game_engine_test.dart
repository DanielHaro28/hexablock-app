import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const playing = PlayingPhase();
  const resolving = ResolvingPhase();
  const paused = PausedPhase();

  group('RN-COM-20', () {
    test('should_start_playing_with_the_initial_state_when_created', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenTheEngineIsCreated();

      // Assert
      engine
        ..thenTheStateIsTheStartingOne()
        ..thenThePhaseIs(playing);
    });

    test(
      'should_return_and_keep_the_new_state_when_the_move_is_valid',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenEveryTurnScores(10);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenTheMoveIsAccepted()
          ..thenTheCellIsTaken(0)
          ..thenTheScoreIs(10)
          ..thenTheOutcomeIs(const Ongoing())
          ..thenTheStateIsTheOneTheMoveLeft();
      },
    );
  });

  group('RN-COM-21', () {
    test(
      'should_keep_the_state_and_phase_when_the_rules_reject_the_move',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenEveryTurnScores(10)
            .givenThePlayerPlayed(0);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenTheMoveIsRejectedBecauseTheCellIsTaken(0)
          ..thenTheStateIsUnchanged()
          ..thenTheScoreIs(10)
          ..thenThePhaseIs(playing);
      },
    );

    test(
      'should_publish_only_move_rejected_when_the_rules_reject_it',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPlayed(0);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenTheOnlyEventOfThePlayIsThatTheCellIsTaken(0)
          ..thenTheListenersGotTheEventsOfThePlayBeforeItReturned();
      },
    );

    test('should_commit_nothing_when_the_rules_reject_the_move', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPlayed(0);

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenNothingWasCommitted();
    });

    test('should_commit_nothing_when_the_phase_refuses_the_move', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPaused();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenNothingWasCommitted();
    });
  });

  group('D-95', () {
    test(
      'should_return_the_reason_of_the_rules_when_they_reject_the_move',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPlayed(0);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenTheMoveIsRejectedBecauseTheCellIsTaken(0);
      },
    );

    test('should_give_the_generic_reason_when_the_rules_use_it', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenThePlayerPlaysOffTheBoard();

      // Assert
      engine.thenTheMoveIsRejectedBecause(const InvalidMove());
    });
  });

  group('RN-COM-24', () {
    test('should_reject_with_not_accepting_moves_when_paused', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPaused();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenTheStateIsUnchanged()
        ..thenThePhaseIs(paused);
    });

    test(
      'should_reject_with_not_accepting_moves_when_the_game_is_lost',
      () async {
        // Arrange: a full board is a defeat
        final engine = GameEngineTestApi()
            .givenThePlayerPlayed(0)
            .givenThePlayerPlayed(1)
            .givenThePlayerPlayed(2);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenThePhaseIs(const GameOverPhase())
          ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves();
      },
    );

    test(
      'should_reject_with_not_accepting_moves_when_the_game_is_won',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenEveryMoveWins()
            .givenThePlayerPlayed(0);

        // Act
        await engine.whenThePlayerPlays(1);

        // Assert
        engine
          ..thenThePhaseIs(const VictoryPhase(canContinue: false))
          ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves();
      },
    );

    test('should_reject_a_move_when_it_is_submitted_while_resolving', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheRulesTryToPlayWhileResolving(
        1,
      );

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheMoveTriedWhileResolvingWasRejected()
        ..thenTheMoveIsAccepted()
        ..thenTheCellIsEmpty(1);
    });

    test(
      'should_publish_move_rejected_when_the_phase_refuses_the_move',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPaused();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenTheOnlyEventOfThePlayIsTheRefusal()
          ..thenTheListenersGotTheEventsOfThePlayBeforeItReturned();
      },
    );
  });

  group('RN-COM-25', () {
    test(
      'should_list_phase_rule_score_and_phase_events_when_the_turn_is_played',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenEveryTurnScores(10);

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert (D-94)
        engine.thenTheEventsOfThePlayAre(const [
          PhaseChanged<FakeCoord>(playing, resolving),
          FakeEvent('apply'),
          FakeEvent('resolve'),
          FakeEvent('afterResolve'),
          ScoreChanged<FakeCoord>(0, 10),
          PhaseChanged<FakeCoord>(resolving, playing),
        ]);
      },
    );

    test(
      'should_leave_out_score_changed_when_the_score_stays_the_same',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenNoEventOfThePlayChangesTheScore();
      },
    );

    test(
      'should_end_with_the_phase_the_turn_led_to_when_the_game_ends',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenEveryMoveWins(
          canKeepPlaying: true,
        );

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenTheLastEventOfThePlayIs(
          const PhaseChanged<FakeCoord>(
            resolving,
            VictoryPhase(canContinue: true),
          ),
        );
      },
    );

    test(
      'should_not_allow_changing_the_events_when_reading_the_result',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenTheEventsOfThePlayCannotBeChanged();
      },
    );
  });

  group('D-32', () {
    test(
      'should_notify_sync_listeners_when_submit_has_not_returned_yet',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenTheListenersGotTheEventsOfThePlayBeforeItReturned();
      },
    );

    test('should_notify_async_listeners_when_submit_has_returned', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenTheLaterListenersGotTheEventsOfThePlayAfterItReturned();
    });

    test('should_throw_when_a_sync_listener_submits_a_move', () async {
      // Arrange
      final engine = GameEngineTestApi().givenAListenerThatPlays(1);

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheListenerWasRefusedEveryTime()
        ..thenTheCellIsEmpty(1);
    });

    test('should_throw_when_a_sync_listener_changes_the_phase', () async {
      // Arrange
      final engine = GameEngineTestApi().givenAListenerThatPauses();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheListenerWasRefusedEveryTime()
        ..thenThePhaseIs(playing);
    });

    test('should_throw_when_a_sync_listener_restores', () async {
      // Arrange
      final engine = GameEngineTestApi().givenAListenerThatRestoresTheStart();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheListenerWasRefusedEveryTime()
        ..thenTheCellIsTaken(0);
    });

    test('should_throw_when_a_sync_listener_closes_the_engine', () async {
      // Arrange
      final engine = GameEngineTestApi().givenAListenerThatClosesTheEngine();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheListenerWasRefusedEveryTime()
        ..thenTheEngineIsOpen();
    });

    test('should_be_closed_when_closed', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenTheEngineIsClosed();

      // Assert
      engine.thenTheEngineIsClosed();
    });

    test('should_throw_when_playing_after_being_closed', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheEngineIsClosed();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenTheCallIsRefused();
    });

    test('should_throw_when_pausing_after_being_closed', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheEngineIsClosed();

      // Act
      await engine.whenThePlayerPauses();

      // Assert
      engine.thenTheCallIsRefused();
    });

    test('should_close_the_event_streams_when_closed', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenTheEngineIsClosed();

      // Assert
      engine.thenTheEventStreamsAreClosed();
    });
  });

  group('RN-COM-31', () {
    test('should_pause_and_publish_the_change_when_playing', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenThePlayerPauses();

      // Assert
      engine
        ..thenThePhaseIs(paused)
        ..thenTheListenersGot(const [PhaseChanged<FakeCoord>(playing, paused)]);
    });

    test(
      'should_play_again_and_publish_the_change_when_resumed_after_a_pause',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPaused();

        // Act
        await engine.whenThePlayerResumes();

        // Assert
        engine
          ..thenThePhaseIs(playing)
          ..thenTheListenersGot(const [
            PhaseChanged<FakeCoord>(paused, playing),
          ]);
      },
    );

    test('should_accept_a_move_when_resumed_after_a_pause', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenThePlayerPaused()
          .givenThePlayerResumed();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenTheMoveIsAccepted();
    });

    test('should_go_to_game_over_when_the_turn_is_a_defeat', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1);

      // Act
      await engine.whenThePlayerPlays(2);

      // Assert
      engine
        ..thenTheOutcomeIs(const Defeat())
        ..thenThePhaseIs(const GameOverPhase());
    });

    test(
      'should_keep_playing_after_a_victory_when_the_rules_allow_it',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenThePlayerPlayed(0);

        // Act
        await engine.whenThePlayerContinues();

        // Assert
        engine
          ..thenThePhaseIs(playing)
          ..thenTheListenersGot(const [
            PhaseChanged<FakeCoord>(VictoryPhase(canContinue: true), playing),
          ]);
      },
    );

    test(
      'should_accept_a_move_when_the_player_kept_playing_after_a_victory',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenEveryMoveWins(canKeepPlaying: true)
            .givenThePlayerPlayed(0)
            .givenThePlayerContinued();

        // Act
        await engine.whenThePlayerPlays(1);

        // Assert
        engine.thenTheMoveIsAccepted();
      },
    );

    test('should_stay_in_victory_when_continuing_is_not_allowed', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenEveryMoveWins()
          .givenThePlayerPlayed(0);

      // Act
      await engine.whenThePlayerContinues();

      // Assert
      engine
        ..thenThePhaseIs(const VictoryPhase(canContinue: false))
        ..thenNothingWasPublished();
    });

    test(
      'should_publish_nothing_when_resuming_a_game_that_is_playing',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerResumes();

        // Assert
        engine
          ..thenThePhaseIs(playing)
          ..thenNothingWasPublished();
      },
    );

    test(
      'should_publish_nothing_when_continuing_a_game_that_is_playing',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerContinues();

        // Assert
        engine
          ..thenThePhaseIs(playing)
          ..thenNothingWasPublished();
      },
    );

    test('should_publish_nothing_when_pausing_a_paused_game', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPaused();

      // Act
      await engine.whenThePlayerPauses();

      // Assert
      engine
        ..thenThePhaseIs(paused)
        ..thenNothingWasPublished();
    });
  });

  group('D-94', () {
    test('should_restore_the_phase_and_state_when_the_rules_throw', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheRulesBreak();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheErrorOfTheRulesReachesTheCaller()
        ..thenThePhaseIs(playing)
        ..thenTheStateIsUnchanged()
        ..thenNothingWasPublished();
    });
  });

  group('D-102', () {
    test('should_keep_playing_with_the_snapshot_when_restored', () async {
      // Arrange
      final engine = GameEngineTestApi().givenThePlayerPlayed(0);

      // Act
      await engine.whenTheGameIsRestoredToTheStart();

      // Assert
      engine
        ..thenTheStateIsTheStartingOne()
        ..thenThePhaseIs(playing);
    });

    test(
      'should_throw_and_change_nothing_when_restored_while_paused',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenThePlayerPlayed(0)
            .givenThePlayerPaused();

        // Act
        await engine.whenTheGameIsRestoredToTheStart();

        // Assert
        engine
          ..thenTheCallIsRefused()
          ..thenTheStateIsUnchanged()
          ..thenThePhaseIs(paused)
          ..thenNothingWasPublished();
      },
    );

    test('should_throw_when_restored_after_being_closed', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheEngineIsClosed();

      // Act
      await engine.whenTheGameIsRestoredToTheStart();

      // Assert
      engine.thenTheCallIsRefused();
    });
  });

  group('RN-COM-63', () {
    test('should_throw_when_restored_after_a_defeat', () async {
      // Arrange: a full board is a defeat
      final engine = GameEngineTestApi()
          .givenThePlayerPlayed(0)
          .givenThePlayerPlayed(1)
          .givenThePlayerPlayed(2);

      // Act
      await engine.whenTheGameIsRestoredToTheStart();

      // Assert
      engine
        ..thenThePhaseIs(const GameOverPhase())
        ..thenTheCallIsRefused();
    });

    test('should_throw_when_restored_after_a_victory', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenEveryMoveWins()
          .givenThePlayerPlayed(0);

      // Act
      await engine.whenTheGameIsRestoredToTheStart();

      // Assert
      engine
        ..thenThePhaseIs(const VictoryPhase(canContinue: false))
        ..thenTheCallIsRefused();
    });
  });

  group('D-103', () {
    test(
      'should_publish_state_restored_then_score_changed_when_restored',
      () async {
        // Arrange
        final engine = GameEngineTestApi()
            .givenEveryTurnScores(10)
            .givenThePlayerPlayed(0);

        // Act
        await engine.whenTheGameIsRestoredToTheStart();

        // Assert
        engine.thenTheListenersGot(const [
          StateRestored<FakeCoord>(),
          ScoreChanged<FakeCoord>(10, 0),
        ]);
      },
    );

    test(
      'should_publish_only_state_restored_when_the_score_is_the_same',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPlayed(0);

        // Act
        await engine.whenTheGameIsRestoredToTheStart();

        // Assert
        engine.thenTheListenersGot(const [StateRestored<FakeCoord>()]);
      },
    );

    test('should_publish_the_same_events_later_when_restored', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenEveryTurnScores(10)
          .givenThePlayerPlayed(0);

      // Act
      await engine.whenTheGameIsRestoredToTheStart();

      // Assert
      engine.thenTheLaterListenersGotAfterTheCallReturned(const [
        StateRestored<FakeCoord>(),
        ScoreChanged<FakeCoord>(10, 0),
      ]);
    });
  });

  group('D-31', () {
    test(
      'should_commit_the_move_and_both_states_when_a_turn_is_played',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine
          ..thenOneTurnWasCommitted()
          ..thenTheCommittedTurnIsTheMoveOn(0);
      },
    );

    test('should_commit_the_turn_when_it_ends_the_game', () async {
      // Arrange
      final engine = GameEngineTestApi().givenEveryMoveWins();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine.thenOneTurnWasCommitted();
    });

    test(
      'should_commit_after_publishing_the_turn_events_when_played',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenThePlayerPlays(0);

        // Assert
        engine.thenTheTurnWasCommittedAfterItsEvents();
      },
    );

    test('should_throw_when_a_commit_listener_calls_the_engine', () async {
      // Arrange
      final engine = GameEngineTestApi().givenACommitListenerThatPauses();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheListenerWasRefusedEveryTime()
        ..thenThePhaseIs(playing);
    });

    test('should_close_the_committed_turns_when_closed', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenTheEngineIsClosed();

      // Assert
      engine.thenTheCommittedTurnsAreClosed();
    });
  });

  group('D-111', () {
    test(
      'should_start_paused_with_the_saved_state_when_built_paused',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenTheGameStartsPaused();

        // Act
        await engine.whenTheEngineIsCreated();

        // Assert
        engine
          ..thenTheStateIsTheStartingOne()
          ..thenThePhaseIs(paused);
      },
    );

    test('should_publish_nothing_when_built_paused', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheGameStartsPaused();

      // Act
      await engine.whenTheEngineIsCreated();

      // Assert
      engine.thenNothingWasPublished();
    });

    test('should_reject_a_move_when_built_paused_and_not_resumed', () async {
      // Arrange
      final engine = GameEngineTestApi().givenTheGameStartsPaused();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheMoveIsRejectedBecauseTheGameIsNotAcceptingMoves()
        ..thenTheStateIsTheStartingOne()
        ..thenTheRulesAppliedNothing();
    });

    test(
      'should_play_again_and_publish_the_change_when_built_paused_and_resumed',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenTheGameStartsPaused();

        // Act
        await engine.whenThePlayerResumes();

        // Assert
        engine
          ..thenThePhaseIs(playing)
          ..thenTheListenersGot(const [
            PhaseChanged<FakeCoord>(paused, playing),
          ]);
      },
    );

    test('should_play_the_move_when_built_paused_and_resumed', () async {
      // Arrange
      final engine = GameEngineTestApi()
          .givenTheGameStartsPaused()
          .givenThePlayerResumed();

      // Act
      await engine.whenThePlayerPlays(0);

      // Assert
      engine
        ..thenTheMoveIsAccepted()
        ..thenThePhaseIs(playing);
    });
  });

  group('D-138', () {
    test('should_find_no_reason_when_checking_a_valid_move', () async {
      // Arrange
      final engine = GameEngineTestApi();

      // Act
      await engine.whenTheMoveIsChecked(0);

      // Assert
      engine.thenTheCheckFindsNothingWrong();
    });

    test(
      'should_give_the_reason_of_the_rules_when_checking_a_rejected_move',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPlayed(0);

        // Act
        await engine.whenTheMoveIsChecked(0);

        // Assert
        engine.thenTheCheckFindsTheCellIsTaken(0);
      },
    );

    test(
      'should_give_not_accepting_moves_when_checking_while_paused',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenThePlayerPaused();

        // Act
        await engine.whenTheMoveIsChecked(0);

        // Assert
        engine.thenTheCheckFindsTheGameIsNotAcceptingMoves();
      },
    );

    test(
      'should_throw_a_state_error_when_checking_on_a_closed_engine',
      () async {
        // Arrange
        final engine = GameEngineTestApi().givenTheEngineIsClosed();

        // Act
        await engine.whenTheMoveIsChecked(0);

        // Assert
        engine.thenTheCallIsRefused();
      },
    );

    test(
      'should_give_the_generic_reason_when_checking_a_move_off_the_board',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenAMoveOffTheBoardIsChecked();

        // Assert
        engine.thenTheCheckFinds(const InvalidMove());
      },
    );

    test(
      'should_change_and_publish_nothing_when_checking_a_valid_move',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenTheMoveIsChecked(0);

        // Assert
        engine
          ..thenTheStateIsUnchanged()
          ..thenThePhaseIs(playing)
          ..thenTheRulesAppliedNothing()
          ..thenNothingWasPublished()
          ..thenNothingWasCommitted();
      },
    );

    test(
      'should_change_and_publish_nothing_when_checking_a_move_off_the_board',
      () async {
        // Arrange
        final engine = GameEngineTestApi();

        // Act
        await engine.whenAMoveOffTheBoardIsChecked();

        // Assert
        engine
          ..thenTheStateIsUnchanged()
          ..thenThePhaseIs(playing)
          ..thenTheRulesAppliedNothing()
          ..thenNothingWasPublished()
          ..thenNothingWasCommitted();
      },
    );
  });
}
