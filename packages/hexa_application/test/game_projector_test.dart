import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('T-33 · GameProjector', () {
    test('should_project_board_and_actions_without_replaying_turn_when_infinite_game_plays', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        pointsPerTurn: 10,
        undoLimit: 2,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      api.whenTheTurnOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenTheLevelIdIs(null)
        ..thenTheScoreIs(10)
        ..thenThePhaseIs(const PlayingPhaseProjection())
        ..thenUndoActionsAre(canUndo: true, canRedo: false, undoSteps: 1)
        ..thenTheBoardHas(
          cellCount: 3,
          occupiedCount: 1,
          coordKey: '0,0',
          content: 'A',
        )
        ..thenTheProjectionsAreImmutable();
    });

    test('should_preserve_active_time_when_snapshot_is_projected_after_time_passes', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame();
      api.givenTimePassed(const Duration(seconds: 42));

      // Act
      api.whenTheCurrentSessionSnapshotIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenTheActiveTimeIs(const Duration(seconds: 42));
    });

    test(
      'should_preserve_event_order_when_accepted_turn_is_projected',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
          width: 3,
          pointsPerTurn: 20,
        );
        await api.givenAMoveWasPlayed(1, label: 'B');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheTurnWasAcceptedWithEvents(const [
            PhaseChangedEventProjection(
              PlayingPhaseProjection(),
              ResolvingPhaseProjection(),
            ),
            VariantEventProjection('fake:apply'),
            VariantEventProjection('fake:resolve'),
            VariantEventProjection('fake:afterResolve'),
            ScoreChangedEventProjection(0, 20),
            PhaseChangedEventProjection(
              ResolvingPhaseProjection(),
              PlayingPhaseProjection(),
            ),
          ]);
      },
    );

    test(
      'should_project_rejection_and_details_when_move_is_rejected',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
          width: 3,
        );
        await api.givenAMoveWasPlayed(0, label: 'A');
        await api.givenAMoveWasPlayed(0, label: 'B');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheTurnWasRejectedWith(
            'cell-occupied',
            details: {'coord': '0,0'},
          )
          ..thenTheProjectionsAreImmutable();
      },
    );

    test('should_project_valid_preview_when_move_is_legal', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      await api.whenAMovePreviewIsProjected(1);

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePreviewIs(isValid: true);
    });

    test('should_project_rejected_preview_when_move_is_blocked', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');

      // Act
      await api.whenAMovePreviewIsProjected(0);

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePreviewIs(isValid: false, rejectionCode: 'cell-occupied');
    });

    test(
      'should_project_level_id_and_paused_phase_when_level_game_is_paused',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedLevelGame(
          levelId: 'level-07',
          width: 2,
          pointsPerTurn: 25,
        );
        await api.givenTheGameWasPaused();

        // Act
        api.whenTheSnapshotIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheLevelIdIs('level-07')
          ..thenThePhaseIs(const PausedPhaseProjection(inRescue: false));
      },
    );

    test(
      'should_project_victory_phase_and_score_when_level_game_is_won',
      () async {
        // Arrange
        final api = await GameProjectionTestApi().givenAStartedLevelGame(
          levelId: 'level-07',
          width: 2,
          pointsPerTurn: 25,
          victoryWhen: (state) => state.score >= 25,
        );
        await api.givenAMoveWasPlayed(0, label: 'W');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenTheLevelIdIs('level-07')
          ..thenTheScoreIs(25)
          ..thenThePhaseIs(const VictoryPhaseProjection(canContinue: false));
      },
    );

    test('should_project_rescue_phase_when_level_game_offers_rescue', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedLevelGame(
        levelId: 'level-09',
        width: 1,
        withRescuePowers: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'R');

      // Act
      api.whenTheTurnOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePhaseIs(const RescuePhaseProjection());
    });

    test('should_project_game_over_when_rescue_ends', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedLevelGame(
        levelId: 'level-09',
        width: 1,
        withRescuePowers: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'R');
      await api.givenRescueWasEnded();

      // Act
      api.whenTheEndRescueOutcomeIsProjected();

      // Assert
      api
        ..thenNoTurnWasReplayed()
        ..thenThePhaseIs(const GameOverPhaseProjection());
    });

    test('should_project_playing_phase_when_engine_phase_is_playing', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const PlayingPhase());

      // Assert
      api.thenThePhaseIs(const PlayingPhaseProjection());
    });

    test('should_project_resolving_phase_when_engine_phase_is_resolving', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const ResolvingPhase());

      // Assert
      api.thenThePhaseIs(const ResolvingPhaseProjection());
    });

    test('should_project_rescue_phase_when_engine_phase_is_rescue', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const RescuePhase());

      // Assert
      api.thenThePhaseIs(const RescuePhaseProjection());
    });

    test('should_project_paused_in_rescue_phase_when_engine_phase_is_paused_in_rescue', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const PausedPhase(inRescue: true));

      // Assert
      api.thenThePhaseIs(const PausedPhaseProjection(inRescue: true));
    });

    test('should_project_victory_can_continue_phase_when_engine_phase_allows_continuing', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const VictoryPhase(canContinue: true));

      // Assert
      api.thenThePhaseIs(const VictoryPhaseProjection(canContinue: true));
    });

    test('should_project_game_over_phase_when_engine_phase_is_game_over', () {
      // Arrange
      final api = GameProjectionTestApi()..givenAnInfiniteGame();

      // Act
      api.whenAPhaseIsProjected(const GameOverPhase());

      // Assert
      api.thenThePhaseIs(const GameOverPhaseProjection());
    });

    test('should_update_undo_actions_when_last_move_is_undone', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        undoLimit: 2,
        allowsRedo: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');
      await api.givenTheLastMoveWasUndone();

      // Act
      api.whenTheSnapshotIsProjected();

      // Assert
      api.thenUndoActionsAre(canUndo: false, canRedo: true, undoSteps: 0);
    });

    test('should_update_redo_actions_when_undone_move_is_redone', () async {
      // Arrange
      final api = await GameProjectionTestApi().givenAStartedInfiniteGame(
        width: 3,
        undoLimit: 2,
        allowsRedo: true,
      );
      await api.givenAMoveWasPlayed(0, label: 'A');
      await api.givenTheLastMoveWasUndone();
      await api.givenTheLastMoveWasRedone();

      // Act
      api.whenTheSnapshotIsProjected();

      // Assert
      api.thenUndoActionsAre(canUndo: true, canRedo: false, undoSteps: 1);
    });
  });
}
