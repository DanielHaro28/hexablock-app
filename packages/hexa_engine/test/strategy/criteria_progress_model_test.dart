import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  // More points first, then fewer moves: two criteria in order (D-219).
  final IProgressModel<FakeAttempt> model = CriteriaProgressModel([
    Criterion.more((attempt) => attempt.points),
    Criterion.fewer((attempt) => attempt.moves),
  ]);

  group('D-219', () {
    test('should_prefer_the_attempt_the_first_criterion_favors_when_it_is_'
        'not_a_tie', () {
      // Arrange
      const better = FakeAttempt(points: 30, moves: 9);
      const worse = FakeAttempt(points: 20, moves: 1);

      // Act
      final order = model.compare(better, worse);

      // Assert
      expect(order, isNegative);
    });

    test('should_put_the_worse_attempt_after_when_the_first_criterion_'
        'decides', () {
      // Arrange
      const worse = FakeAttempt(points: 20, moves: 1);
      const better = FakeAttempt(points: 30, moves: 9);

      // Act
      final order = model.compare(worse, better);

      // Assert
      expect(order, isPositive);
    });

    test('should_let_the_next_criterion_decide_when_the_first_one_ties', () {
      // Arrange
      const better = FakeAttempt(points: 30, moves: 3);
      const worse = FakeAttempt(points: 30, moves: 4);

      // Act
      final order = model.compare(better, worse);

      // Assert
      expect(order, isNegative);
    });

    test('should_compare_as_equal_when_every_criterion_ties', () {
      // Arrange
      const first = FakeAttempt(points: 30, moves: 3);
      const second = FakeAttempt(points: 30, moves: 3);

      // Act
      final order = model.compare(first, second);

      // Assert
      expect(order, 0);
    });

    test('should_prefer_the_lower_value_when_the_criterion_is_fewer', () {
      // Arrange
      final fewerMoves = CriteriaProgressModel<FakeAttempt>([
        Criterion.fewer((attempt) => attempt.moves),
      ]);

      // Act
      final order = fewerMoves.compare(
        const FakeAttempt(points: 0, moves: 2),
        const FakeAttempt(points: 99, moves: 5),
      );

      // Assert
      expect(order, isNegative);
    });

    test('should_compare_as_equal_when_there_are_no_criteria', () {
      // Arrange
      final none = CriteriaProgressModel<FakeAttempt>(const []);

      // Act
      final order = none.compare(
        const FakeAttempt(points: 1, moves: 1),
        const FakeAttempt(points: 2, moves: 2),
      );

      // Assert
      expect(order, 0);
    });

    test('should_order_the_attempts_best_first_when_sorting_with_it', () {
      // Arrange
      final attempts = [
        const FakeAttempt(points: 20, moves: 2),
        const FakeAttempt(points: 30, moves: 5),
        const FakeAttempt(points: 30, moves: 4),
      ];

      // Act
      attempts.sort(model.compare);

      // Assert: the best attempt is taken whole, never mixed with another.
      expect(attempts, const [
        FakeAttempt(points: 30, moves: 4),
        FakeAttempt(points: 30, moves: 5),
        FakeAttempt(points: 20, moves: 2),
      ]);
    });
  });
}
