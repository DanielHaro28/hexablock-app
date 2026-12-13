import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/ui/components/abi_sip_timeline.dart';

/// The instant [percent] of the first loop of the sip.
Duration _loop(int percent) => Duration(
  microseconds:
      AbiSipTimeline.delay.inMicroseconds +
      AbiSipTimeline.period.inMicroseconds * percent ~/ 100,
);

AbiSipPose _at(AbiSipPart part, Duration elapsed) =>
    AbiSipTimeline.poseOf(part, elapsed);

void main() {
  group('PRG-05', () {
    test('should_rest_with_closed_eyes_when_the_loop_has_not_started', () {
      // Act
      const elapsed = Duration(milliseconds: 299);

      // Assert
      expect(_at(AbiSipPart.eyesClosed, elapsed).opacity, 1);
      expect(_at(AbiSipPart.eyesHappy, elapsed).opacity, 0);
      expect(_at(AbiSipPart.steamLeft, elapsed).opacity, 1);
      expect(_at(AbiSipPart.cup, elapsed), const AbiSipPose());
    });

    test('should_wiggle_the_antennae_when_in_the_second_frame', () {
      // Act
      final elapsed = _loop(21);

      // Assert
      expect(_at(AbiSipPart.antennaLeft, elapsed).degrees, closeTo(-8, 0.1));
      expect(_at(AbiSipPart.antennaRight, elapsed).degrees, closeTo(8, 0.1));
      expect(_at(AbiSipPart.marks, elapsed).opacity, closeTo(1, 0.01));
    });

    test('should_smile_with_happy_eyes_when_in_the_third_frame', () {
      // Act
      final elapsed = _loop(40);

      // Assert
      expect(_at(AbiSipPart.eyesHappy, elapsed).opacity, 1);
      expect(_at(AbiSipPart.eyesClosed, elapsed).opacity, 0);
    });

    test('should_open_the_wings_when_in_the_fourth_frame', () {
      // Act
      final elapsed = _loop(58);

      // Assert
      expect(_at(AbiSipPart.wingLeft, elapsed).degrees, closeTo(-22, 0.1));
      expect(_at(AbiSipPart.wingRight, elapsed).degrees, closeTo(22, 0.1));
    });

    test('should_tilt_the_cup_when_in_the_sip_frame', () {
      // Act
      final pose = _at(AbiSipPart.cup, _loop(75));

      // Assert
      expect(pose.degrees, closeTo(-10, 0.1));
      expect(pose.dy, closeTo(-3, 0.1));
    });

    test('should_rest_again_when_in_the_last_frame', () {
      // Act
      final elapsed = _loop(90);

      // Assert
      expect(_at(AbiSipPart.cup, elapsed), const AbiSipPose());
      expect(_at(AbiSipPart.wingLeft, elapsed), const AbiSipPose());
      expect(_at(AbiSipPart.eyesClosed, elapsed).opacity, 1);
    });

    test('should_sip_again_when_the_loop_repeats', () {
      // Act
      final pose = _at(AbiSipPart.cup, _loop(175));

      // Assert
      expect(pose.degrees, closeTo(-10, 0.1));
    });

    test('should_hide_steam_and_sparkle_when_abi_is_still', () {
      // Act
      double opacity(AbiSipPart part) =>
          AbiSipTimeline.stillPoseOf(part).opacity;

      // Assert
      expect(opacity(AbiSipPart.steamLeft), 0);
      expect(opacity(AbiSipPart.steamRight), 0);
      expect(opacity(AbiSipPart.spark), 0);
      expect(opacity(AbiSipPart.petal), 0);
      expect(opacity(AbiSipPart.eyesClosed), 1);
    });

    test('should_keep_the_steam_visible_when_motion_is_reduced', () {
      // Act
      AbiSipPose pose(AbiSipPart part) => AbiSipTimeline.calmPoseOf(part);

      // Assert
      expect(pose(AbiSipPart.steamLeft), const AbiSipPose());
      expect(pose(AbiSipPart.steamRight), const AbiSipPose());
      expect(pose(AbiSipPart.eyesHappy).opacity, 0);
      expect(pose(AbiSipPart.marks).opacity, 0);
    });
  });
}
