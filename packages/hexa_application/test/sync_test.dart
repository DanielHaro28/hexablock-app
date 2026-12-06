import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The values of a sync, built directly: they are value objects
/// (ESTRATEGIA-PRUEBAS §5.1).
void main() {
  group('D-49', () {
    test('should_refuse_the_revisions_when_they_miss_a_level', () {
      // Arrange
      final progress = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(),
        'lvl-002': ProgressMother.attempt(),
      });

      // Act
      PendingProgress build() => PendingProgress(
        ProgressMother.game,
        progress,
        {const ResultKey.level('lvl-001'): 1},
      );

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_refuse_the_revisions_when_a_record_names_a_level', () {
      // Arrange
      final progress = ProgressMother.record();

      // Act
      PendingProgress build() => PendingProgress(
        ProgressMother.game,
        progress,
        {const ResultKey.level('lvl-001'): 1},
      );

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_refuse_a_progress_without_results', () {
      // Arrange
      final progress = LevelsProgress(const {});

      // Act
      PendingProgress build() =>
          PendingProgress(ProgressMother.game, progress, const {});

      // Assert
      expect(build, throwsArgumentError);
    });

    test('should_name_each_level_when_the_progress_has_levels', () {
      // Arrange
      final progress = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(),
        'lvl-002': ProgressMother.attempt(),
      });

      // Act
      final results = PendingProgress.resultsOf(progress);

      // Assert
      expect(results, {
        const ResultKey.level('lvl-001'),
        const ResultKey.level('lvl-002'),
      });
    });
  });

  group('RN-COM-86', () {
    test('should_count_as_pending_what_was_sent_and_not_confirmed', () {
      // Arrange
      const report = SyncReport(sent: 3, confirmed: 1);

      // Act
      final stillPending = report.stillPending;

      // Assert
      expect(stillPending, 2);
    });
  });
}
