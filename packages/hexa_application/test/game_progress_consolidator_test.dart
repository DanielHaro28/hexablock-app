import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('T-38 · GameProgressConsolidator', () {
    test('should_mark_record_unknown_when_initial_record_read_fails', () async {
      // Arrange
      final api = GameProgressConsolidatorTestApi()
        ..givenARecordGame(record: 100)
        ..givenReadingProgressFails();

      // Act
      await api.whenReadingInitialRecord();

      // Assert
      api
        ..thenProgressStateIs(record: null, recordKnown: false)
        ..thenLastFailureIs(const PersistenceFailure());
    });

    test(
      'should_keep_record_unknown_when_ending_runs_over_unread_record',
      () async {
        // Arrange
        final api = GameProgressConsolidatorTestApi()
          ..givenARecordGame()
          ..givenReadingProgressFails()
          ..givenInitialRecordWasRead();

        // Act
        await api.whenApplyingEnding(score: 500);

        // Assert
        api.thenProgressStateIs(
          record: null,
          recordKnown: false,
          newRecord: false,
        );
      },
    );

    test(
      'should_apply_level_receipt_when_ending_has_levels_progress',
      () async {
        // Arrange
        final api = GameProgressConsolidatorTestApi()
          ..givenALevelGame(levelId: 'level-1', moves: 3);
        final attempt = LevelAttempt(
          stars: 3,
          moves: 3,
          score: 120,
          achievedAt: ProgressMother.now,
        );

        // Act
        await api.whenApplyingEnding(
          score: 120,
          receipt: LevelsProgress({'level-1': attempt}),
          completedLevelId: 'level-1',
        );

        // Assert
        api.thenProgressStateIs(bestAttempt: attempt);
      },
    );

    test(
      'should_reset_session_markers_when_resetting_session_progress',
      () async {
        // Arrange
        final attempt = LevelAttempt(
          stars: 3,
          moves: 3,
          score: 120,
          achievedAt: ProgressMother.now,
        );
        final api = GameProgressConsolidatorTestApi()
          ..givenALevelGame(levelId: 'level-1', moves: 3)
          ..givenEndingWasApplied(
            score: 120,
            receipt: LevelsProgress({'level-1': attempt}),
            completedLevelId: 'level-1',
          );

        // Act
        await api.whenResettingSessionProgress();

        // Assert
        api.thenProgressStateIs(bestAttempt: null);
      },
    );

    test(
      'should_report_changed_when_consolidate_level_after_win_succeeds',
      () async {
        // Arrange
        final api = GameProgressConsolidatorTestApi()
          ..givenALevelGame(levelId: 'level-1', moves: 2);

        // Act
        await api.whenConsolidatingLevelAfterWin(score: 80);

        // Assert
        api
          ..thenChangedIs(true)
          ..thenLastFailureIs(null)
          ..thenProgressStateIs(
            bestAttempt: LevelAttempt(
              moves: 2,
              score: 80,
              achievedAt: ProgressMother.now,
            ),
          );
      },
    );

    test('should_clear_new_record_when_post_end_record_save_fails', () async {
      // Arrange
      final api = GameProgressConsolidatorTestApi()
        ..givenARecordGame(record: 20)
        ..givenInitialRecordWasRead()
        ..givenEndingWasApplied(score: 60)
        ..givenSavingProgressFails();

      // Act
      await api.whenConsolidatingRecordAfterEnd(score: 60);

      // Assert
      api
        ..thenChangedIs(true)
        ..thenLastFailureIs(const PersistenceFailure())
        ..thenProgressStateIs(record: 20, recordKnown: true, newRecord: false);
    });
  });
}
