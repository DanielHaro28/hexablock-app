import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexablock_app/frameworks/theme/app_motion.dart';
import 'package:hexablock_app/frameworks/ui/game/move_timeline.dart';

import '../../../support/move_animation_driver.dart';

const GameEvent<HexCoord> _slide = ScoreChanged(0, 1);
const GameEvent<HexCoord> _merge = ScoreChanged(1, 2);
const GameEvent<HexCoord> _spawn = ScoreChanged(2, 3);

void main() {
  group('T-26 · continuous MoveAnimation timeline', () {
    testWidgets(
      'should_advance_progress_and_block_interaction_when_timeline_plays',
      (tester) async {
        // Arrange
        final driver = MoveAnimationDriver(tester);
        await driver.whenAContinuousMoveArrives(const [], cellValue: 1);

        // Act
        await driver.whenAContinuousMoveArrives(
          [_slide],
          cellValue: 2,
          duration: const Duration(milliseconds: 400),
        );
        await driver.whenTimePasses(const Duration(milliseconds: 200));

        // Assert
        driver
          ..thenPlayingIs(true)
          ..thenProgressIsCloseTo(0.5)
          ..thenPreviousBoardHad(1);
      },
    );

    testWidgets(
      'should_report_events_at_their_timeline_cues_and_finish_cleanly',
      (tester) async {
        // Arrange
        final driver = MoveAnimationDriver(tester);
        await driver.whenAContinuousMoveArrives(const [], cellValue: 1);

        // Act
        await driver.whenAContinuousMoveArrives(
          [_slide, _merge, _spawn],
          cellValue: 2,
          duration: const Duration(milliseconds: 400),
          cues: const [
            TimelineCue(at: 0, event: _slide),
            TimelineCue(at: 0.5, event: _merge),
          ],
        );
        driver.thenTheEventsShownAre([_slide]);

        await driver.whenTimePasses(const Duration(milliseconds: 200));
        driver.thenTheEventsShownAre([_slide, _merge]);

        await driver.whenTimePasses(const Duration(milliseconds: 250));

        // Assert
        driver
          ..thenPlayingIs(false)
          ..thenDrawnBoardHas(2)
          ..thenTheEventsShownAre([_slide, _merge, _spawn]);
      },
    );

    testWidgets(
      'should_shorten_timeline_to_reducedFade_when_disableAnimations_is_true',
      (tester) async {
        // Arrange
        final driver = MoveAnimationDriver(tester)
            .givenReducedMotion(enabled: true);
        await driver.whenAContinuousMoveArrives(const [], cellValue: 1);

        // Act
        await driver.whenAContinuousMoveArrives(
          [_slide],
          cellValue: 2,
          duration: const Duration(milliseconds: 600),
        );
        await driver.whenTimePasses(
          AppMotion.reducedFade + const Duration(milliseconds: 20),
        );

        // Assert
        driver
          ..thenPlayingIs(false)
          ..thenTheEventsShownAre([_slide]);
      },
    );

    testWidgets('should_flush_pending_events_when_interrupted_by_a_new_move', (
      tester,
    ) async {
      // Arrange
      final driver = MoveAnimationDriver(tester);
      await driver.whenAContinuousMoveArrives(const [], cellValue: 1);
      await driver.whenAContinuousMoveArrives(
        [_slide, _merge],
        cellValue: 2,
        cues: [
          const TimelineCue(at: 0, event: _slide),
          const TimelineCue(at: 0.8, event: _merge),
        ],
        duration: const Duration(milliseconds: 200),
      );
      await driver.whenTimePasses(const Duration(milliseconds: 50));
      driver.thenTheEventsShownAre([_slide]);

      // Act: interrupt before _merge cue fires.
      await driver.whenAContinuousMoveArrives(
        [_spawn],
        cellValue: 3,
        cues: [const TimelineCue(at: 0, event: _spawn)],
        duration: const Duration(milliseconds: 200),
      );

      // Assert: _merge from the interrupted move was flushed before _spawn.
      driver.thenTheEventsShownAre([_slide, _merge, _spawn]);
    });

    testWidgets(
      'should_cancel_active_animation_when_board_changes_with_empty_events',
      (tester) async {
        // Arrange
        final driver = MoveAnimationDriver(tester);
        await driver.whenAContinuousMoveArrives(const [], cellValue: 1);
        await driver.whenAContinuousMoveArrives(
          [_slide],
          cellValue: 2,
          duration: const Duration(milliseconds: 200),
        );
        driver.thenPlayingIs(true);

        // Act: emit const [] with same board (e.g. preview), then const []
        // with a changed board (e.g. undo/restart).
        await driver.whenAContinuousMoveArrives(
          const [],
          cellValue: 2,
          duration: Duration.zero,
        );
        driver.thenPlayingIs(true);
        await driver.whenAContinuousMoveArrives(const [], cellValue: 9);

        // Assert
        driver
          ..thenPlayingIs(false)
          ..thenDrawnBoardHas(9);
      },
    );

    testWidgets(
      'should_not_replay_events_when_refreshed_with_same_event_batch_id',
      (tester) async {
        // Arrange
        final driver = MoveAnimationDriver(tester);
        await driver.givenAContinuousMoveFinished(
          [_slide],
          cellValue: 2,
          eventBatchId: 1,
        );

        // Act
        await driver.whenAContinuousMoveArrives(
          const [ScoreChanged(0, 1)],
          cellValue: 2,
          eventBatchId: 1,
          duration: const Duration(milliseconds: 200),
        );

        // Assert
        driver
          ..thenPlayingIs(false)
          ..thenTheEventsShownAre([_slide]);
      },
    );
  });
}
