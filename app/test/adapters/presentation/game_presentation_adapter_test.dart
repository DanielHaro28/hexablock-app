import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/adapters/presentation/game/game_presentation_models.dart';

import '../../support/game_presentation_test_api.dart';

void main() {
  group('T-33 · GamePresentationAdapter', () {
    test(
      'should_adapt_infinite_projection_to_immutable_view_state_when_ready',
      () {
        // Arrange
        final api = GamePresentationTestApi()
          ..givenAnInfiniteProjection(
            score: 40,
            record: 100,
            newRecord: false,
            activeTime: const Duration(seconds: 12),
          );

        // Act
        api.whenStateIsAdapted();

        // Assert
        api
          ..thenViewIsReady(
            expectedScore: 40,
            expectedLevelId: null,
            expectedExtra: const TestExtraVisual('extra:infinite'),
            expectedPhase: const PlayingViewModel(),
            expectedActions: const GameActionsViewModel(
              canPause: true,
              canResume: false,
              canContinue: false,
              canEndRescue: false,
              isEnded: false,
              canUndo: true,
              canRedo: false,
              undoSteps: 1,
              supportsPowers: true,
              awaitingPayment: false,
            ),
            expectedActiveTime: const Duration(seconds: 12),
            expectedRecord: 100,
            expectedNewRecord: false,
            expectedCells: const [
              BoardCellViewModel(
                coordKey: '0,0',
                content: TestCellVisual('v:A'),
              ),
              BoardCellViewModel(coordKey: '1,0', content: null),
            ],
          )
          ..thenViewModelsAreImmutable();
      },
    );

    test(
      'should_preserve_event_order_and_level_id_when_turn_outcome_is_accepted',
      () {
        // Arrange
        final api = GamePresentationTestApi()
          ..givenALevelTurnOutcome(levelId: 'level-03', accepted: true);

        // Act
        api.whenTurnOutcomeIsAdapted();

        // Assert
        api
          ..thenViewIsReady(
            expectedScore: 50,
            expectedLevelId: 'level-03',
            expectedExtra: const TestExtraVisual('extra:level'),
            expectedPhase: const VictoryViewModel(canContinue: false),
            expectedActiveTime: const Duration(seconds: 30),
            expectedCells: const [
              BoardCellViewModel(
                coordKey: '0,0',
                content: TestCellVisual('v:B'),
              ),
            ],
          )
          ..thenEventsAre(const [
            VariantEventViewModel('anim:clear'),
            ScoreChangedViewModel(20, 50),
            PhaseChangedViewModel(
              ResolvingViewModel(),
              VictoryViewModel(canContinue: false),
            ),
          ])
          ..thenViewModelsAreImmutable();
      },
    );

    test('should_adapt_rejection_and_event_when_turn_outcome_is_rejected', () {
      // Arrange
      final api = GamePresentationTestApi()
        ..givenALevelTurnOutcome(levelId: 'level-03', accepted: false);

      // Act
      api.whenTurnOutcomeIsAdapted();

      // Assert
      api
        ..thenViewIsReady(
          expectedScore: 20,
          expectedLevelId: 'level-03',
          expectedExtra: const TestExtraVisual('extra:level'),
          expectedPhase: const PlayingViewModel(),
          expectedRejectionCode: 'blocked',
          expectedCells: const [
            BoardCellViewModel(coordKey: '0,0', content: TestCellVisual('v:B')),
          ],
        )
        ..thenEventsAre([MoveRejectedViewModel(RejectionViewModel('blocked'))]);
    });

    test(
      'should_adapt_game_over_view_state_when_end_rescue_outcome_is_adapted',
      () {
        // Arrange
        final api = GamePresentationTestApi()
          ..givenAnEndRescueOutcome(levelId: 'level-05', score: 75);

        // Act
        api.whenEndRescueOutcomeIsAdapted();

        // Assert
        api
          ..thenViewIsReady(
            expectedScore: 75,
            expectedLevelId: 'level-05',
            expectedExtra: const TestExtraVisual('extra:rescue-ended'),
            expectedPhase: const GameOverViewModel(),
            expectedActiveTime: const Duration(seconds: 45),
            expectedCells: const [
              BoardCellViewModel(
                coordKey: '0,0',
                content: TestCellVisual('v:R'),
              ),
            ],
          )
          ..thenViewModelsAreImmutable();
      },
    );

    test('should_adapt_valid_move_preview_when_move_is_legal', () {
      // Arrange
      final api = GamePresentationTestApi()..givenAMovePreview(coordKey: '1,0');

      // Act
      api.whenPreviewIsAdapted();

      // Assert
      api.thenPreviewIs(isValid: true, move: const TestPreviewVisual('1,0'));
    });

    test('should_adapt_rejected_move_preview_when_move_is_blocked', () {
      // Arrange
      final api = GamePresentationTestApi()
        ..givenAMovePreview(coordKey: '1,0', rejectionCode: 'cell-occupied');

      // Act
      api.whenPreviewIsAdapted();

      // Assert
      api.thenPreviewIs(
        isValid: false,
        move: const TestPreviewVisual('1,0'),
        rejectionCode: 'cell-occupied',
      );
    });

    test('should_match_rejection_view_model_in_set_when_details_reversed', () {
      final a = RejectionViewModel('blocked', details: {'x': '1', 'y': '2'});
      final b = RejectionViewModel('blocked', details: {'y': '2', 'x': '1'});

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect({a}.contains(b), isTrue);
    });
  });
}
