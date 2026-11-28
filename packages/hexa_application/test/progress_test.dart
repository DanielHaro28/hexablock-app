// Value objects: built with their Mother, without a Testing API (D-176).
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  const game = GameKey('fake-game', 'fake-shape');
  final later = ProgressMother.earlier.add(const Duration(hours: 1));

  group('D-45', () {
    test('should_equal_another_attempt_when_all_fields_match', () {
      // Arrange
      final attempt = ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000);
      final same = ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000);
      final moreMoves = ProgressMother.attempt(
        moves: 4,
        stars: 3,
        timeMs: 28000,
      );

      // Act
      final equal = attempt == same && attempt.hashCode == same.hashCode;
      final different = attempt == moreMoves;

      // Assert
      expect(equal, isTrue);
      expect(different, isFalse);
    });

    test(
      'should_equal_another_levels_progress_when_entries_match_in_any_order',
      () {
        // Arrange
        final first = ProgressMother.attempt(moves: 3, stars: 3);
        final second = ProgressMother.attempt(moves: 5, score: 210, at: later);
        final levels = ProgressMother.levels({
          'lvl-001': first,
          'lvl-002': second,
        });
        final reordered = ProgressMother.levels({
          'lvl-002': second,
          'lvl-001': first,
        });
        final fewer = ProgressMother.levels({'lvl-001': first});

        // Act
        final equal =
            levels == reordered && levels.hashCode == reordered.hashCode;
        final different = levels == fewer;

        // Assert
        expect(equal, isTrue);
        expect(different, isFalse);
      },
    );

    test(
      'should_keep_levels_unmodifiable_when_source_map_is_mutated_or_edited',
      () {
        // Arrange
        final source = <String, LevelAttempt>{
          'lvl-001': ProgressMother.attempt(),
        };
        final progress = ProgressMother.levels(source);

        // Act
        source['lvl-002'] = ProgressMother.attempt(moves: 4, at: later);

        // Assert
        expect(progress.levels.keys, ['lvl-001']);
        expect(
          () => progress.levels['lvl-003'] = ProgressMother.attempt(moves: 1),
          throwsUnsupportedError,
        );
      },
    );

    test('should_equal_another_game_result_when_fields_match', () {
      // Arrange
      const model = _FakeAttemptModel();
      const score = HighScoreResult(game, 100);
      const sameScore = HighScoreResult(game, 100);
      const level = LevelCompletedResult(
        game,
        levelId: 'lvl-001',
        moves: 3,
        stars: 3,
        timeMs: 28000,
        model: model,
      );
      const sameLevel = LevelCompletedResult(
        game,
        levelId: 'lvl-001',
        moves: 3,
        stars: 3,
        timeMs: 28000,
        model: model,
      );

      // Act
      final scoresEqual =
          score == sameScore && score.hashCode == sameScore.hashCode;
      final levelsEqual =
          level == sameLevel && level.hashCode == sameLevel.hashCode;
      final kindsEqual = score == level;

      // Assert
      expect(scoresEqual, isTrue);
      expect(levelsEqual, isTrue);
      expect(kindsEqual, isFalse);
    });
  });
}

final class _FakeAttemptModel implements IProgressModel<LevelAttempt> {
  const _FakeAttemptModel();

  @override
  int compare(LevelAttempt a, LevelAttempt b) => a.moves.compareTo(b.moves);
}
