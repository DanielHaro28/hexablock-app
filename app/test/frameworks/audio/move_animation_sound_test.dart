import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_topologies/hexa_topologies.dart';

import '../../support/move_animation_driver.dart';

const GameEvent<HexCoord> _first = ScoreChanged(0, 1);
const GameEvent<HexCoord> _second = ScoreChanged(1, 2);
const GameEvent<HexCoord> _unframed = ScoreChanged(2, 3);

void main() {
  group('D-166 · each event sounds when the board shows it', () {
    testWidgets('should_report_every_event_at_once_when_there_are_no_frames', (
      tester,
    ) async {
      // Arrange
      final driver = MoveAnimationDriver(tester);
      await driver.whenAMoveArrives(const []);

      // Act
      await driver.whenAMoveArrives([_first, _second]);

      // Assert
      driver.thenTheEventsShownAre([_first, _second]);
    });

    testWidgets('should_report_each_event_with_its_frame', (tester) async {
      // Arrange
      final driver = MoveAnimationDriver(tester);
      await driver.whenAMoveArrives(const []);

      // Act
      await driver.whenAMoveArrives(
        [_first, _second, _unframed],
        framed: [_first, _second],
      );

      // Assert
      driver.thenTheEventsShownAre([_first]);
    });

    testWidgets('should_report_the_rest_once_when_the_animation_ends', (
      tester,
    ) async {
      // Arrange
      final driver = MoveAnimationDriver(tester);
      await driver.whenAMoveArrives(const []);
      await driver.whenAMoveArrives(
        [_first, _second, _unframed],
        framed: [_first, _second],
      );

      // Act
      await driver.whenTheAnimationEnds();

      // Assert
      driver.thenTheEventsShownAre([_first, _second, _unframed]);
    });

    testWidgets('should_report_an_equal_event_with_its_own_frame', (
      tester,
    ) async {
      // Arrange: the first and the third frame start equal events
      final driver = MoveAnimationDriver(tester);
      await driver.whenAMoveArrives(const []);
      await driver.whenAMoveArrives(
        [_first, _second, _first],
        framed: [_first, _second, _first],
      );

      // Act
      await driver.whenOneFrameGoesBy();

      // Assert: the second copy waits for the third frame
      driver.thenTheEventsShownAre([_first, _second]);
    });

    testWidgets('should_report_nothing_when_it_appears_after_a_move', (
      tester,
    ) async {
      // Arrange
      final driver = MoveAnimationDriver(tester);

      // Act: the animation is built again with the events of the last move
      await driver.whenAMoveArrives(
        [_first, _second, _unframed],
        framed: [_first, _second],
      );
      await driver.whenTheAnimationEnds();

      // Assert
      driver.thenTheEventsShownAre(const []);
    });
  });
}
