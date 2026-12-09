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
        final driver = MoveAnimationDriver(
          tester,
        ).givenReducedMotion(enabled: true);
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
  });
}
