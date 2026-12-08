import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// The best attempt of Hexa Sort is a comparator, a pure function of two
/// attempts (RN-HS-71), so it is called directly (D-176: no Testing API for
/// pure functions). The attempt is a record here: the criterion does not
/// depend on how the app keeps an attempt (D-230).
void main() {
  final IProgressModel<({int moves, int score})> model = sortBestAttempt(
    moves: (attempt) => attempt.moves,
    score: (attempt) => attempt.score,
  );

  group('RN-HS-71', () {
    test('should_prefer_fewer_moves_when_the_other_attempt_scored_more', () {
      // Arrange
      const fewerMoves = (moves: 12, score: 300);
      const moreMoves = (moves: 14, score: 2448);

      // Act
      final order = model.compare(fewerMoves, moreMoves);

      // Assert
      expect(order, isNegative);
    });

    test('should_put_more_moves_after_when_the_moves_differ', () {
      // Arrange
      const moreMoves = (moves: 14, score: 2448);
      const fewerMoves = (moves: 12, score: 300);

      // Act
      final order = model.compare(moreMoves, fewerMoves);

      // Assert
      expect(order, isPositive);
    });

    test('should_prefer_the_higher_score_when_the_moves_tie', () {
      // Arrange
      const higher = (moves: 14, score: 2448);
      const lower = (moves: 14, score: 2300);

      // Act
      final order = model.compare(higher, lower);

      // Assert
      expect(order, isNegative);
    });

    test('should_compare_as_equal_when_moves_and_score_tie', () {
      // Arrange
      const first = (moves: 14, score: 2448);
      const second = (moves: 14, score: 2448);

      // Act
      final order = model.compare(first, second);

      // Assert
      expect(order, 0);
    });
  });
}
