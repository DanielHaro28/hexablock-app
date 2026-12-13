import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-243', () {
    test('should_credit_the_starting_guest_when_the_active_profile_changes_before_a_score', () async {
      // Arrange
      final progress = ProgressTestApi()
          .givenTheGuestStartedBeforeSwitchingAccount();
      // Act
      await progress.whenTheStartedGamesScoreIsSaved(100);
      // Assert
      progress.thenOnlyTheGuestHasProgress();
      await progress.thenOnlyTheStartingGuestEarnedHoney();
    });
    test('should_credit_the_starting_guest_when_the_active_profile_changes_before_a_level', () async {
      // Arrange
      final progress = ProgressTestApi()
          .givenTheGuestStartedBeforeSwitchingAccount();
      // Act
      await progress.whenTheStartedGamesLevelIsSaved();
      // Assert
      progress.thenOnlyTheGuestHasProgress();
      await progress.thenOnlyTheStartingGuestEarnedHoney();
    });
  });
  final earlier = ProgressMother.earlier;
  final now = ProgressMother.now;

  group('E-POD-4', () {
    test(
      'should_keep_the_ranked_record_when_a_power_improves_progress',
      () async {
        // Arrange
        final progress = ProgressTestApi().givenTheGuestHas(
          ProgressMother.record(score: 7500),
        );

        // Act
        await progress.whenAScoreIsSaved(9000, powersUsed: 1);

        // Assert
        progress.thenTheRecordsAre(overall: 9000, ranked: 7500);
      },
    );
  });

  group('RN-COM-116', () {
    test(
      'should_improve_only_the_ranked_record_when_the_overall_record_is_higher',
      () async {
        // Arrange
        final progress = ProgressTestApi().givenTheGuestHas(
          ProgressMother.record(
            score: 9000,
            ranked: (score: 7500, achievedAt: earlier),
          ),
        );

        // Act
        await progress.whenAScoreIsSaved(8000);

        // Assert
        progress.thenTheRecordsAre(overall: 9000, ranked: 8000);
      },
    );

    test('should_keep_a_completed_level_without_a_ranked_attempt_when_a_power_was_used', () async {
      // Arrange
      final progress = ProgressTestApi();

      // Act
      await progress.whenALevelIsCompleted('lvl-001', moves: 3, powersUsed: 1);

      // Assert
      progress.thenTheActiveProfileHas(
        ProgressMother.levels({
          'lvl-001': ProgressMother.attempt(at: now),
        }, ranked: {}),
      );
    });
  });

  group('D-158', () {
    test(
      'should_not_lose_a_better_record_saved_meanwhile_when_a_result_arrives',
      () async {
        // Arrange: outside one unit, both would read 80 and 90 would win
        final progress = ProgressTestApi().givenTheGuestHas(
          ProgressMother.record(score: 80),
        );

        // Act: neither waits for the other
        await progress.whenTwoScoresAreSavedAtOnce(100, 90);

        // Assert
        progress.thenTheActiveProfileHas(
          ProgressMother.record(score: 100, at: now),
        );
      },
    );

    test(
      'should_keep_the_best_record_when_two_results_are_saved_at_once',
      () async {
        // Arrange: one use case for both, as the app shares its repository
        final progress = ProgressTestApi();

        // Act: neither waits for the other
        await progress.whenTwoScoresAreSavedAtOnce(100, 50);

        // Assert
        progress.thenTheActiveProfileHas(
          ProgressMother.record(score: 100, at: now),
        );
      },
    );
  });

  group('RN-HL-71', () {
    test(
      'should_save_the_score_as_the_record_when_it_beats_the_record',
      () async {
        // Arrange
        final progress = ProgressTestApi().givenTheGuestHas(
          ProgressMother.record(score: 100),
        );

        // Act
        await progress.whenAScoreIsSaved(101);

        // Assert
        progress.thenTheNewRecordIs(101);
      },
    );

    test('should_keep_the_record_when_the_score_equals_it', () async {
      // Arrange
      final record = ProgressMother.record(score: 100);
      final progress = ProgressTestApi().givenTheGuestHas(record);

      // Act
      await progress.whenAScoreIsSaved(100);

      // Assert
      progress
        ..thenTheKeptProgressIs(record)
        ..thenTheActiveProfileHas(record);
    });

    test('should_keep_the_record_when_the_score_is_lower', () async {
      // Arrange
      final record = ProgressMother.record(score: 100);
      final progress = ProgressTestApi().givenTheGuestHas(record);

      // Act
      await progress.whenAScoreIsSaved(40);

      // Assert
      progress
        ..thenTheKeptProgressIs(record)
        ..thenTheActiveProfileHas(record);
    });

    test(
      'should_save_the_first_score_as_the_record_when_there_is_none',
      () async {
        // Arrange
        final progress = ProgressTestApi();

        // Act
        await progress.whenAScoreIsSaved(0);

        // Assert
        progress.thenTheNewRecordIs(0);
      },
    );

    test('should_date_the_record_with_the_clock_when_it_is_saved', () async {
      // Arrange
      final progress = ProgressTestApi()
          .givenTheTimeIs(DateTime.utc(2026, 11, 24, 18, 30))
          .givenTimePasses(const Duration(seconds: 5));

      // Act
      await progress.whenAScoreIsSaved(10);

      // Assert
      progress.thenTheActiveProfileHas(
        ProgressMother.record(
          score: 10,
          at: DateTime.utc(2026, 11, 24, 18, 30, 5),
        ),
      );
    });
  });

  group('RN-COM-80', () {
    test(
      'should_keep_each_cell_shape_apart_when_another_one_has_a_record',
      () async {
        // Arrange
        final otherShape = ProgressMother.record(score: 500);
        final progress = ProgressTestApi().givenTheGuestHasOnAnotherShape(
          otherShape,
        );

        // Act
        await progress.whenAScoreIsSaved(20);

        // Assert
        progress
          ..thenTheNewRecordIs(20)
          ..thenTheGuestStillHasOnAnotherShape(otherShape);
      },
    );

    test(
      'should_save_under_active_profile_when_an_account_is_active',
      () async {
        // Arrange
        final guestRecord = ProgressMother.record(score: 500);
        final progress = ProgressTestApi()
            .givenTheGuestHas(guestRecord)
            .givenAnActiveAccount();

        // Act
        await progress.whenAScoreIsSaved(120);

        // Assert
        progress
          ..thenTheNewRecordIs(120)
          ..thenTheGuestStillHas(guestRecord);
      },
    );
  });

  group('RN-COM-83', () {
    test('should_save_first_level_attempt_when_there_is_none', () async {
      // Arrange
      final progress = ProgressTestApi();

      // Act
      await progress.whenALevelIsCompleted(
        'lvl-001',
        moves: 4,
        stars: 2,
        timeMs: 30000,
      );

      // Assert
      final expected = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(
          moves: 4,
          stars: 2,
          timeMs: 30000,
          at: now,
        ),
      });
      progress
        ..thenTheKeptProgressIs(expected)
        ..thenTheActiveProfileHas(expected);
    });

    test(
      'should_preserve_other_levels_when_completing_another_level',
      () async {
        // Arrange
        final first = ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000);
        final progress = ProgressTestApi().givenTheGuestHas(
          ProgressMother.levels({'lvl-001': first}),
        );

        // Act
        await progress.whenALevelIsCompleted('lvl-002', moves: 5, score: 210);

        // Assert
        final expected = ProgressMother.levels({
          'lvl-001': first,
          'lvl-002': ProgressMother.attempt(moves: 5, score: 210, at: now),
        });
        progress
          ..thenTheKeptProgressIs(expected)
          ..thenTheActiveProfileHas(expected);
      },
    );

    test('should_replace_level_attempt_when_new_attempt_is_better', () async {
      // Arrange
      final progress = ProgressTestApi().givenTheGuestHas(
        ProgressMother.levels({
          'lvl-001': ProgressMother.attempt(moves: 4, stars: 2, timeMs: 30000),
        }),
      );

      // Act
      await progress.whenALevelIsCompleted(
        'lvl-001',
        moves: 3,
        stars: 3,
        timeMs: 38000,
      );

      // Assert
      final expected = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(
          moves: 3,
          stars: 3,
          timeMs: 38000,
          at: now,
        ),
      });
      progress
        ..thenTheKeptProgressIs(expected)
        ..thenTheActiveProfileHas(expected);
    });

    test(
      'should_keep_existing_level_attempt_when_new_attempt_is_worse',
      () async {
        // Arrange
        final existing = ProgressMother.levels({
          'lvl-001': ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000),
        });
        final progress = ProgressTestApi().givenTheGuestHas(existing);

        // Act
        await progress.whenALevelIsCompleted(
          'lvl-001',
          moves: 5,
          stars: 2,
          timeMs: 15000,
        );

        // Assert
        progress
          ..thenTheKeptProgressIs(existing)
          ..thenTheActiveProfileHas(existing);
      },
    );

    test(
      'should_keep_existing_level_attempt_when_tied_and_achieved_later',
      () async {
        // Arrange
        final existing = ProgressMother.levels({
          'lvl-001': ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000),
        });
        final progress = ProgressTestApi()
            .givenTheGuestHas(existing)
            .givenTheTimeIs(earlier.add(const Duration(minutes: 5)));

        // Act
        await progress.whenALevelIsCompleted(
          'lvl-001',
          moves: 3,
          stars: 3,
          timeMs: 28000,
        );

        // Assert
        progress
          ..thenTheKeptProgressIs(existing)
          ..thenTheActiveProfileHas(existing);
      },
    );

    test('should_keep_existing_level_attempt_when_tied_and_achieved_at_the_same_time', () async {
      // Arrange
      final existing = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000),
      });
      final progress = ProgressTestApi()
          .givenTheGuestHas(existing)
          .givenTheTimeIs(earlier);

      // Act
      await progress.whenALevelIsCompleted(
        'lvl-001',
        moves: 3,
        stars: 3,
        timeMs: 28000,
      );

      // Assert: nothing is queued to sync either (see RN-COM-105 below).
      progress
        ..thenTheKeptProgressIs(existing)
        ..thenTheActiveProfileHas(existing);
    });

    test(
      'should_replace_level_attempt_when_tied_and_achieved_earlier',
      () async {
        // Arrange
        final progress = ProgressTestApi()
            .givenTheGuestHas(
              ProgressMother.levels({
                'lvl-001': ProgressMother.attempt(
                  moves: 3,
                  stars: 3,
                  timeMs: 28000,
                  at: earlier.add(const Duration(minutes: 5)),
                ),
              }),
            )
            .givenTheTimeIs(earlier);

        // Act
        await progress.whenALevelIsCompleted(
          'lvl-001',
          moves: 3,
          stars: 3,
          timeMs: 28000,
        );

        // Assert
        final expected = ProgressMother.levels({
          'lvl-001': ProgressMother.attempt(
            moves: 3,
            stars: 3,
            timeMs: 28000,
            at: earlier,
          ),
        });
        progress
          ..thenTheKeptProgressIs(expected)
          ..thenTheActiveProfileHas(expected);
      },
    );

    test(
      'should_throw_state_error_when_result_shape_mismatches_saved_progress',
      () async {
        // Arrange
        final record = ProgressMother.record(score: 100);
        final progress = ProgressTestApi().givenTheGuestHas(record);

        // Act
        await progress.whenALevelIsCompleted('lvl-001', moves: 3);

        // Assert
        progress
          ..thenSavingFailsBecauseTheProgressHasAnotherShape()
          ..thenTheActiveProfileHas(record)
          ..thenTheUnitOfWorkIsUndone();
      },
    );
  });

  group('RN-COM-105', () {
    test('should_queue_nothing_to_sync_when_the_score_equals_the_record_at'
        '_the_same_time', () async {
      // Arrange
      final record = ProgressMother.record(score: 100, at: now);
      final progress = ProgressTestApi().givenAnActiveAccount(progress: record);

      // Act
      await progress.whenAScoreIsSaved(100);

      // Assert
      progress
        ..thenTheKeptProgressIs(record)
        ..thenNothingIsQueuedToSync();
    });

    test('should_queue_nothing_to_sync_when_the_attempt_equals_the_saved_one'
        '_at_the_same_time', () async {
      // Arrange
      final existing = ProgressMother.levels({
        'lvl-001': ProgressMother.attempt(moves: 3, stars: 3, timeMs: 28000),
      });
      final progress = ProgressTestApi()
          .givenAnActiveAccount(progress: existing)
          .givenTheTimeIs(earlier);

      // Act
      await progress.whenALevelIsCompleted(
        'lvl-001',
        moves: 3,
        stars: 3,
        timeMs: 28000,
      );

      // Assert
      progress
        ..thenTheKeptProgressIs(existing)
        ..thenNothingIsQueuedToSync();
    });
  });
}
