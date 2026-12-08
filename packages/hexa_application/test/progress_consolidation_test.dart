import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The consolidation of the progress is a pure function of two versions of
/// the same progress (RN-COM-83, D-213), so it is called directly with the
/// values of [ProgressMother] (D-176: no Testing API for pure functions).
void main() {
  final later = ProgressMother.earlier.add(const Duration(hours: 1));

  group('E-COM-2', () {
    // The values of `docs/contracts/examples/E-COM-2.*.json`.
    LevelAttempt attempt(int stars, int seconds, int moves, String at) =>
        ProgressMother.attempt(
          stars: stars,
          timeMs: seconds * 1000,
          moves: moves,
          at: DateTime.parse(at),
        );
    final device = ProgressMother.levels({
      'fit-hex-001': attempt(2, 30, 4, '2026-11-10T14:00:00Z'),
      'fit-hex-002': attempt(3, 35, 2, '2026-11-10T14:05:00Z'),
      'fit-hex-003': attempt(1, 180, 15, '2026-11-10T14:12:00Z'),
    });
    final server = ProgressMother.levels({
      'fit-hex-001': attempt(3, 38, 3, '2026-11-09T20:00:00Z'),
      'fit-hex-002': attempt(3, 28, 3, '2026-11-09T20:10:00Z'),
      'fit-hex-004': attempt(2, 60, 8, '2026-11-09T20:30:00Z'),
    });
    final consolidated = ProgressMother.levels({
      'fit-hex-001': server.levels['fit-hex-001']!,
      'fit-hex-002': server.levels['fit-hex-002']!,
      'fit-hex-003': device.levels['fit-hex-003']!,
      'fit-hex-004': server.levels['fit-hex-004']!,
    });

    test('should_give_the_consolidated_progress_when_the_device_and_the_server'
        '_are_combined', () {
      // Arrange
      final model = ProgressMother.byStarsTimeMoves;

      // Act
      final result = ProgressConsolidation.of(device, server, model: model);

      // Assert
      expect(result, consolidated);
    });

    test('should_change_nothing_when_the_result_is_consolidated_again', () {
      // Arrange
      final model = ProgressMother.byStarsTimeMoves;

      // Act
      final result = ProgressConsolidation.of(
        consolidated,
        server,
        model: model,
      );

      // Assert
      expect(result, consolidated);
    });
  });

  group('RN-COM-83', () {
    test('should_keep_every_level_when_each_side_completed_others', () {
      // Arrange
      final first = ProgressMother.levels({'a': ProgressMother.attempt()});
      final second = ProgressMother.levels({'b': ProgressMother.attempt()});

      // Act
      final result = ProgressConsolidation.of(
        first,
        second,
        model: ProgressMother.fewestMoves,
      );

      // Assert
      expect(
        result,
        ProgressMother.levels({
          'a': ProgressMother.attempt(),
          'b': ProgressMother.attempt(),
        }),
      );
    });

    test('should_keep_the_higher_record_when_both_sides_have_one', () {
      // Arrange
      final lower = ProgressMother.record(score: 90);
      final higher = ProgressMother.record(score: 120, at: later);

      // Act
      final result = ProgressConsolidation.of(lower, higher);

      // Assert
      expect(result, higher);
    });

    test('should_take_the_better_attempt_whole_when_another_is_better_in_one'
        '_criterion', () {
      // Arrange
      final faster = ProgressMother.attempt(stars: 2, timeMs: 30000, moves: 4);
      final moreStars = ProgressMother.attempt(
        stars: 3,
        timeMs: 38000,
        moves: 3,
        at: later,
      );

      // Act
      final result = ProgressConsolidation.bestAttempt(
        faster,
        moreStars,
        ProgressMother.byStarsTimeMoves,
      );

      // Assert
      expect(result, moreStars);
    });
  });

  group('RN-COM-84', () {
    test('should_give_the_same_progress_when_the_order_changes', () {
      // Arrange
      final first = ProgressMother.levels({
        'a': ProgressMother.attempt(moves: 5),
        'b': ProgressMother.attempt(moves: 2),
      });
      final second = ProgressMother.levels({
        'a': ProgressMother.attempt(moves: 3, at: later),
        'b': ProgressMother.attempt(moves: 4, at: later),
      });

      // Act
      final result = ProgressConsolidation.of(
        second,
        first,
        model: ProgressMother.fewestMoves,
      );

      // Assert
      expect(
        result,
        ProgressConsolidation.of(
          first,
          second,
          model: ProgressMother.fewestMoves,
        ),
      );
    });
  });

  group('RN-COM-105', () {
    test(
      'should_keep_the_earlier_attempt_when_both_tie_in_every_criterion',
      () {
        // Arrange
        final earlier = ProgressMother.attempt(moves: 3);
        final tied = ProgressMother.attempt(moves: 3, at: later);

        // Act
        final result = ProgressConsolidation.bestAttempt(
          tied,
          earlier,
          ProgressMother.fewestMoves,
        );

        // Assert
        expect(result, earlier);
      },
    );

    test('should_keep_the_earlier_record_when_both_have_the_same_score', () {
      // Arrange
      final earlier = ProgressMother.record(score: 100);
      final tied = ProgressMother.record(score: 100, at: later);

      // Act
      final result = ProgressConsolidation.of(tied, earlier);

      // Assert
      expect(result, earlier);
    });
  });

  group('D-213', () {
    test('should_throw_an_argument_error_when_the_shapes_differ', () {
      // Arrange
      final record = ProgressMother.record();
      final levels = ProgressMother.levels({'a': ProgressMother.attempt()});

      // Act
      VariantProgress act() => ProgressConsolidation.of(
        record,
        levels,
        model: ProgressMother.fewestMoves,
      );

      // Assert
      expect(act, throwsArgumentError);
    });

    test('should_throw_an_argument_error_when_levels_have_no_rule_of_the_best'
        '_attempt', () {
      // Arrange
      final first = ProgressMother.levels({'a': ProgressMother.attempt()});
      final second = ProgressMother.levels({'a': ProgressMother.attempt()});

      // Act
      VariantProgress act() => ProgressConsolidation.of(first, second);

      // Assert
      expect(act, throwsArgumentError);
    });
  });
}
