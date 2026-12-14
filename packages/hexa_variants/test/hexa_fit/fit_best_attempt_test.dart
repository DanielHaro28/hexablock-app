import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_variants/hexa_variants.dart';
import 'package:test/test.dart';

/// The best attempt of Hexa Fit is a comparator, a pure function of two
/// attempts (RN-HF-71), so it is called directly (D-176: no Testing API for
/// pure functions). The attempt is a record here: the criterion does not
/// depend on how the app keeps an attempt (D-213, D-230).
void main() {
  final IProgressModel<({int stars, int timeMs, int moves})> model =
      fitBestAttempt(
        stars: (attempt) => attempt.stars,
        timeMs: (attempt) => attempt.timeMs,
        moves: (attempt) => attempt.moves,
      );

  group('E-HF-4', () {
    test('should_prefer_the_second_attempt_when_it_took_less_time', () {
      // Arrange: same stars, so the time decides and the moves do not
      const first = (stars: 2, timeMs: 50000, moves: 2);
      const second = (stars: 2, timeMs: 45000, moves: 3);

      // Act
      final order = model.compare(second, first);

      // Assert
      expect(order, isNegative);
    });
  });

  group('E-COM-3', () {
    test('should_order_the_attempts_as_the_ranking_of_the_level_when_the_app_compares_them', () {
      // Arrange: Hexa Fit, level 3, as the example ranks it (Beto, Ana, Caro)
      const ana = (stars: 3, timeMs: 50000, moves: 4);
      const beto = (stars: 3, timeMs: 50000, moves: 3);
      const caro = (stars: 2, timeMs: 30000, moves: 6);
      final attempts = [ana, caro, beto];

      // Act
      attempts.sort(model.compare);

      // Assert: the same order the API gives, which the app also uses to
      // keep its own best attempt
      expect(attempts, [beto, ana, caro]);
    });
  });

  group('RN-HF-71', () {
    test('should_prefer_more_stars_when_the_other_attempt_was_faster', () {
      // Arrange
      const moreStars = (stars: 3, timeMs: 38000, moves: 3);
      const faster = (stars: 2, timeMs: 30000, moves: 4);

      // Act
      final order = model.compare(moreStars, faster);

      // Assert
      expect(order, isNegative);
    });

    test('should_prefer_less_time_when_the_stars_tie', () {
      // Arrange
      const faster = (stars: 3, timeMs: 28000, moves: 3);
      const slower = (stars: 3, timeMs: 35000, moves: 2);

      // Act
      final order = model.compare(faster, slower);

      // Assert
      expect(order, isNegative);
    });

    test('should_prefer_fewer_moves_when_the_stars_and_the_time_tie', () {
      // Arrange
      const fewerMoves = (stars: 2, timeMs: 60000, moves: 7);
      const moreMoves = (stars: 2, timeMs: 60000, moves: 8);

      // Act
      final order = model.compare(fewerMoves, moreMoves);

      // Assert
      expect(order, isNegative);
    });

    test('should_compare_as_equal_when_every_criterion_ties', () {
      // Arrange
      const first = (stars: 1, timeMs: 180000, moves: 15);
      const second = (stars: 1, timeMs: 180000, moves: 15);

      // Act
      final order = model.compare(first, second);

      // Assert
      expect(order, 0);
    });
  });
}
