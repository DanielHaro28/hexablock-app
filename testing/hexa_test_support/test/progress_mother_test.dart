import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  // ProgressMother.byStarsTimeMoves stands for the rule of the best attempt
  // that the app registers for a variant with stars and time (D-56): an
  // attempt without a time compares as the slowest, as in the app, never as
  // the fastest.

  group('D-56', () {
    test('should_rank_an_attempt_without_a_time_below_one_with_a_time_when'
        '_the_stars_tie', () {
      // Arrange
      final model = ProgressMother.byStarsTimeMoves;
      final withTime = ProgressMother.attempt(
        moves: 3,
        stars: 2,
        timeMs: 60000,
      );
      final withoutTime = ProgressMother.attempt(moves: 3, stars: 2);

      // Act
      final order = model.compare(withTime, withoutTime);

      // Assert
      expect(order, lessThan(0));
    });
  });
}
