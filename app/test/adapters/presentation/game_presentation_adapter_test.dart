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
          ..givenAnInfiniteProjection(score: 40, record: 100, newRecord: false);

        // Act
        api.whenStateIsAdapted();

        // Assert
        api
          ..thenViewIsReady(
            expectedScore: 40,
            expectedLevelId: null,
            expectedExtra: const TestExtraVisual('extra:infinite'),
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
      'should_preserve_event_order_and_level_id_when_turn_outcome_is_adapted',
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

    test(
      'should_adapt_move_preview_when_valid_or_rejected',
      () {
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
      },
    );
  });
}
