import 'package:hexa_topologies/hexa_topologies.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:hexa_variants_test_support/hexa_variants_test_support.dart';
import 'package:test/test.dart';

/// The scoring policy is a pure function of the state and the events
/// (RN-HS-60), so it is called directly, with the states of
/// [SortStateMother] (D-176: no Testing API for pure functions). The
/// values are those of D-12 unless a test says otherwise.
void main() {
  const center = HexCoord(0, 0);
  const east = HexCoord(1, 0);
  const red = ColorStackMother.red;
  final policy = SortScoring<HexCoord>(
    SortScoringConfig(pointsPerTile: 1, pointsPerGoal: 100),
  );

  group('RN-HS-60', () {
    test('should_give_1_point_per_tile_when_blocks_are_transferred', () {
      // Act
      final points = policy.pointsFor(SortStateMother.state(), [
        const StackTransferred(center, east, red, 3),
        const StackTransferred(east, center, red, 2),
      ]);

      // Assert
      expect(points, 5);
    });

    test('should_give_100_points_per_goal_when_goals_are_met', () {
      // Act
      final points = policy.pointsFor(SortStateMother.state(), [
        const GoalCompleted(east, red, 10),
        const GoalCompleted(center, red, 12),
      ]);

      // Assert
      expect(points, 200);
    });

    test('should_give_nothing_when_a_stack_is_placed_or_offered', () {
      // Arrange
      final stack = ColorStackMother.of('GRR');

      // Act
      final points = policy.pointsFor(SortStateMother.state(), [
        StackPlaced(center, stack),
        StackOffered(stack),
      ]);

      // Assert
      expect(points, 0);
    });
  });

  group('RNF-11', () {
    test(
      'should_use_the_configured_values_when_they_are_not_those_of_d_12',
      () {
        // Arrange
        final configured = SortScoring<HexCoord>(
          SortScoringConfig(pointsPerTile: 2, pointsPerGoal: 50),
        );

        // Act
        final points = configured.pointsFor(SortStateMother.state(), [
          const StackTransferred(center, east, red, 3),
          const GoalCompleted(east, red, 10),
        ]);

        // Assert
        expect(points, 56);
      },
    );

    test('should_throw_when_the_points_per_tile_are_not_positive', () {
      // Act
      SortScoringConfig build() =>
          SortScoringConfig(pointsPerTile: 0, pointsPerGoal: 100);

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_throw_when_the_points_per_goal_are_not_positive', () {
      // Act
      SortScoringConfig build() =>
          SortScoringConfig(pointsPerTile: 1, pointsPerGoal: 0);

      // Assert
      expect(build, throwsArgumentError);
    });
  });
}
