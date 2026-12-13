import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('T-33 · GameProjector', () {
    test(
      'should_project_board_and_actions_without_replaying_turn_when_infinite_game_plays',
      () async {
        // Arrange
        final api = GameProjectionTestApi()
          ..givenAnInfiniteGame(width: 3, pointsPerTurn: 10, undoLimit: 2);
        await api.whenTheGameStarts();
        await api.whenThePlayerPlays(0, label: 'A');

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
      },
    );

    test(
      'should_preserve_event_order_when_accepted_turn_is_projected',
      () async {
        // Arrange
        final api = GameProjectionTestApi()
          ..givenAnInfiniteGame(width: 3, pointsPerTurn: 20);
        await api.whenTheGameStarts();
        await api.whenThePlayerPlays(1, label: 'B');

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
        final api = GameProjectionTestApi()..givenAnInfiniteGame(width: 3);
        await api.whenTheGameStarts();
        await api.whenThePlayerPlays(0, label: 'A');
        await api.whenThePlayerPlays(0, label: 'B');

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

    test(
      'should_project_valid_and_rejected_previews_when_checking_moves',
      () async {
        // Arrange
        final api = GameProjectionTestApi()..givenAnInfiniteGame(width: 3);
        await api.whenTheGameStarts();
        await api.whenThePlayerPlays(0, label: 'A');

        // Act & Assert (valid)
        await api.whenAMovePreviewIsProjected(1);
        api
          ..thenNoTurnWasReplayed()
          ..thenThePreviewIs(isValid: true);

        // Act & Assert (rejected)
        await api.whenAMovePreviewIsProjected(0);
        api
          ..thenNoTurnWasReplayed()
          ..thenThePreviewIs(
            isValid: false,
            rejectionCode: 'cell-occupied',
          );
      },
    );

    test(
      'should_project_level_id_victory_and_pause_when_level_game_plays',
      () async {
        // Arrange
        final api = GameProjectionTestApi()
          ..givenALevelGame(
            levelId: 'level-07',
            width: 2,
            pointsPerTurn: 25,
            victoryWhen: (state) => state.score >= 25,
          );
        await api.whenTheGameStarts(levelId: 'level-07');
        await api.whenTheGameIsPaused();

        // Act
        api.whenTheSnapshotIsProjected();

        // Assert paused
        api
          ..thenNoTurnWasReplayed()
          ..thenTheLevelIdIs('level-07')
          ..thenThePhaseIs(const PausedPhaseProjection(inRescue: false));

        // Arrange victory
        await api.whenTheGameIsResumed();
        await api.whenThePlayerPlays(0, label: 'W');

        // Act
        api.whenTheTurnOutcomeIsProjected();

        // Assert victory
        api
          ..thenNoTurnWasReplayed()
          ..thenTheScoreIs(25)
          ..thenThePhaseIs(const VictoryPhaseProjection(canContinue: false));
      },
    );

    test(
      'should_project_rescue_and_end_rescue_when_level_game_offers_rescue',
      () async {
        // Arrange
        final api = GameProjectionTestApi()
          ..givenALevelGame(
            levelId: 'level-09',
            width: 1,
            withRescuePowers: true,
          );
        await api.whenTheGameStarts(levelId: 'level-09');
        await api.whenThePlayerPlays(0, label: 'R');

        // Act (rescue offer)
        api.whenTheTurnOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenThePhaseIs(const RescuePhaseProjection());

        // Act (end rescue)
        await api.whenThePlayerEndsRescue();
        api.whenTheEndRescueOutcomeIsProjected();

        // Assert
        api
          ..thenNoTurnWasReplayed()
          ..thenThePhaseIs(const GameOverPhaseProjection());
      },
    );

    test(
      'should_project_all_engine_phases_when_mapped_directly',
      () {
        // Arrange
        final api = GameProjectionTestApi()..givenAnInfiniteGame();

        // Act & Assert
        api.whenAPhaseIsProjected(const PlayingPhase());
        api.thenThePhaseIs(const PlayingPhaseProjection());

        api.whenAPhaseIsProjected(const ResolvingPhase());
        api.thenThePhaseIs(const ResolvingPhaseProjection());

        api.whenAPhaseIsProjected(const RescuePhase());
        api.thenThePhaseIs(const RescuePhaseProjection());

        api.whenAPhaseIsProjected(const PausedPhase(inRescue: true));
        api.thenThePhaseIs(const PausedPhaseProjection(inRescue: true));

        api.whenAPhaseIsProjected(const VictoryPhase(canContinue: true));
        api.thenThePhaseIs(const VictoryPhaseProjection(canContinue: true));

        api.whenAPhaseIsProjected(const GameOverPhase());
        api.thenThePhaseIs(const GameOverPhaseProjection());
      },
    );

    test(
      'should_update_undo_and_redo_actions_when_undoing_and_redoing',
      () async {
        // Arrange
        final api = GameProjectionTestApi()
          ..givenAnInfiniteGame(width: 3, undoLimit: 2, allowsRedo: true);
        await api.whenTheGameStarts();
        await api.whenThePlayerPlays(0, label: 'A');

        // Act (undo)
        await api.whenThePlayerUndoes();
        api.whenTheSnapshotIsProjected();

        // Assert
        api.thenUndoActionsAre(canUndo: false, canRedo: true, undoSteps: 0);

        // Act (redo)
        await api.whenThePlayerRedoes();
        api.whenTheSnapshotIsProjected();

        // Assert
        api.thenUndoActionsAre(canUndo: true, canRedo: false, undoSteps: 1);
      },
    );
  });
}
