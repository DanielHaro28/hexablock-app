import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/persistence_test_api.dart';

/// `DriftProgressRepository` keeps the progress of each profile, game and
/// topology (ARQ-04 §2, RN-COM-80), marks what waits to be sent (D-49) and
/// writes a whole progress or nothing (RNF-35).
void main() {
  const linesHex = GameKey('hexa-lines', 'hex');
  const linesSquare = GameKey('hexa-lines', 'square');
  const mergeHex = GameKey('hexa-merge', 'hex');
  const fitHex = GameKey('hexa-fit', 'hex');
  const sortHex = GameKey('hexa-sort', 'hex');
  final account = ProfileMother.account(id: 'user-7', displayName: 'Beto');
  // With milliseconds, so a date that loses them when stored would fail.
  final date = DateTime.utc(2026, 11, 25, 12, 30, 15, 250);
  final later = DateTime.utc(2026, 11, 25, 13);

  group('D-243', () {
    test('should_store_and_queue_score_for_the_starting_profile_when_active_changes', () async {
      // Arrange
      final persistence = PersistenceTestApi();
      // Act
      await persistence.whenTheGameEndsAfterSwitchingProfile(
        const HighScoreResult(linesHex, 100),
        account,
      );
      // Assert
      await persistence.thenTheStoredProgressIs(
        const ProfileId('starter'),
        linesHex,
        ProgressMother.record(score: 100, at: ProgressMother.now),
      );
      await persistence.thenNothingIsStoredFor(account.id, linesHex);
      await persistence.thenTheRecordIsPendingAtRevision(
        const ProfileId('starter'),
        linesHex,
        1,
      );
    });
    test('should_store_and_queue_level_for_the_starting_profile_when_active_changes', () async {
      // Arrange
      final persistence = PersistenceTestApi();
      // Act
      await persistence.whenTheGameEndsAfterSwitchingProfile(
        LevelCompletedResult(
          fitHex,
          levelId: 'level-1',
          moves: 5,
          stars: 3,
          model: ProgressMother.byStarsTimeMoves,
        ),
        account,
      );
      // Assert
      await persistence.thenTheStoredProgressIs(
        const ProfileId('starter'),
        fitHex,
        ProgressMother.levels({
          'level-1': ProgressMother.attempt(
            moves: 5,
            stars: 3,
            at: ProgressMother.now,
          ),
        }),
      );
      await persistence.thenNothingIsStoredFor(account.id, fitHex);
      await persistence.thenTheLevelIsAtRevision(
        'level-1',
        1,
        pending: true,
        profile: const ProfileId('starter'),
      );
    });
  });

  group('RN-COM-80', () {
    test('should_return_null_when_nothing_was_saved', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenTheProgressIsLoaded(ProfileId.guest, linesHex);

      // Assert
      persistence.thenTheLoadedProgressIs(null);
    });

    test(
      'should_save_and_load_high_score_with_utc_timestamp_when_record_exists',
      () async {
        // Arrange: a UTC date is only equal to a UTC date.
        final record = ProgressMother.record(score: 1240, at: date);
        final persistence = PersistenceTestApi().givenTheProgressWasSaved(
          ProfileId.guest,
          linesHex,
          record,
        );

        // Act
        await persistence.whenTheProgressIsLoaded(ProfileId.guest, linesHex);

        // Assert
        persistence.thenTheLoadedProgressIs(record);
      },
    );

    test(
      'should_load_the_stars_and_time_of_each_level_when_they_were_saved',
      () async {
        // Arrange
        final levels = ProgressMother.levels({
          'fit-hex-001': ProgressMother.attempt(
            stars: 3,
            timeMs: 28000,
            at: date,
          ),
          'fit-hex-002': ProgressMother.attempt(
            moves: 6,
            stars: 2,
            timeMs: 45000,
            at: later,
          ),
        });
        final persistence = PersistenceTestApi().givenTheProgressWasSaved(
          ProfileId.guest,
          fitHex,
          levels,
        );

        // Act
        await persistence.whenTheProgressIsLoaded(ProfileId.guest, fitHex);

        // Assert
        persistence.thenTheLoadedProgressIs(levels);
      },
    );

    test('should_load_a_level_score_without_stars_when_it_was_saved', () async {
      // Arrange
      final levels = ProgressMother.levels({
        'sort-hex-001': ProgressMother.attempt(moves: 10, score: 224, at: date),
      });
      final persistence = PersistenceTestApi().givenTheProgressWasSaved(
        ProfileId.guest,
        sortHex,
        levels,
      );

      // Act
      await persistence.whenTheProgressIsLoaded(ProfileId.guest, sortHex);

      // Assert
      persistence.thenTheLoadedProgressIs(levels);
    });

    // Four progresses that differ only in the profile, the game or the
    // topology: each one loads only its own.
    final kept = <String, (ProfileId, GameKey, int)>{
      'guest_hexa_lines_on_hex': (ProfileId.guest, linesHex, 100),
      'guest_hexa_lines_on_square': (ProfileId.guest, linesSquare, 200),
      'guest_hexa_merge_on_hex': (ProfileId.guest, mergeHex, 300),
      'account_hexa_lines_on_hex': (account.id, linesHex, 900),
    };
    for (final MapEntry(key: name, value: (profile, game, score))
        in kept.entries) {
      test('should_load_only_its_own_progress_when_loading_$name', () async {
        // Arrange
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              ProfileId.guest,
              linesHex,
              ProgressMother.record(score: 100),
            )
            .givenTheProgressWasSaved(
              ProfileId.guest,
              linesSquare,
              ProgressMother.record(score: 200),
            )
            .givenTheProgressWasSaved(
              ProfileId.guest,
              mergeHex,
              ProgressMother.record(score: 300),
            )
            .givenTheProgressWasSaved(
              account.id,
              linesHex,
              ProgressMother.record(score: 900),
            );

        // Act
        await persistence.whenTheProgressIsLoaded(profile, game);

        // Assert
        persistence.thenTheLoadedProgressIs(
          ProgressMother.record(score: score),
        );
      });
    }

    test('should_keep_the_progress_when_the_app_is_reopened_offline', () async {
      // Arrange
      final record = ProgressMother.record(score: 1500);
      final levels = ProgressMother.levels({
        'fit-hex-001': ProgressMother.attempt(stars: 3, timeMs: 38000),
      });
      final persistence = PersistenceTestApi()
          .givenTheProgressWasSaved(ProfileId.guest, linesHex, record)
          .givenTheProgressWasSaved(ProfileId.guest, fitHex, levels);

      // Act
      await persistence.whenTheAppIsReopened();

      // Assert
      await persistence.thenTheStoredProgressIs(
        ProfileId.guest,
        linesHex,
        record,
      );
      await persistence.thenTheStoredProgressIs(
        ProfileId.guest,
        fitHex,
        levels,
      );
    });
  });

  group('RN-COM-81', () {
    test('should_not_mark_a_guest_record_pending_when_it_is_saved', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenTheProgressIsSaved(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(score: 100),
      );

      // Assert
      await persistence.thenTheRecordIsAtRevision(
        ProfileId.guest,
        linesHex,
        1,
        pending: false,
      );
    });

    test('should_not_mark_a_guest_record_pending_when_it_is_updated', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheProgressWasSaved(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(score: 100),
      );

      // Act
      await persistence.whenTheProgressIsSaved(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(score: 250, at: later),
      );

      // Assert
      await persistence.thenTheRecordIsAtRevision(
        ProfileId.guest,
        linesHex,
        2,
        pending: false,
      );
    });

    test('should_not_mark_guest_levels_pending_when_they_are_saved', () async {
      // Arrange
      final persistence = PersistenceTestApi();

      // Act
      await persistence.whenTheProgressIsSaved(
        ProfileId.guest,
        fitHex,
        ProgressMother.levels({
          'fit-hex-001': ProgressMother.attempt(stars: 3, timeMs: 28000),
        }),
      );

      // Assert
      await persistence.thenTheLevelIsAtRevision(
        'fit-hex-001',
        1,
        pending: false,
      );
    });

    test(
      'should_not_mark_guest_levels_pending_when_they_are_updated',
      () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTheProgressWasSaved(
          ProfileId.guest,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': ProgressMother.attempt(moves: 4, stars: 2),
          }),
        );

        // Act
        await persistence.whenTheProgressIsSaved(
          ProfileId.guest,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': ProgressMother.attempt(stars: 3, at: later),
          }),
        );

        // Assert
        await persistence.thenTheLevelIsAtRevision(
          'fit-hex-001',
          2,
          pending: false,
        );
      },
    );
  });

  group('RN-COM-107', () {
    test('should_mark_progress_pending_when_saved_for_an_account_after_guest_played', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheProgressWasSaved(
            ProfileId.guest,
            linesHex,
            ProgressMother.record(score: 100),
          )
          .givenTheActiveProfileIs(account);

      // Act
      await persistence.whenTheProgressIsSaved(
        account.id,
        linesHex,
        ProgressMother.record(score: 100, at: later),
      );

      // Assert
      await persistence.thenTheRecordIsAtRevision(
        ProfileId.guest,
        linesHex,
        1,
        pending: false,
      );
      await persistence.thenTheRecordIsAtRevision(
        account.id,
        linesHex,
        1,
        pending: true,
      );
    });
  });

  group('D-49', () {
    test(
      'should_mark_a_record_pending_at_revision_1_when_it_is_first_saved',
      () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTheActiveProfileIs(
          account,
        );

        // Act
        await persistence.whenTheProgressIsSaved(
          account.id,
          linesHex,
          ProgressMother.record(score: 100),
        );

        // Assert
        await persistence.thenTheRecordIsPendingAtRevision(
          account.id,
          linesHex,
          1,
        );
      },
    );

    test(
      'should_mark_the_record_pending_at_the_next_revision_when_saved_again',
      () async {
        // Arrange
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              account.id,
              linesHex,
              ProgressMother.record(score: 100),
            );

        // Act
        await persistence.whenTheProgressIsSaved(
          account.id,
          linesHex,
          ProgressMother.record(score: 250, at: later),
        );

        // Assert
        await persistence.thenTheRecordIsPendingAtRevision(
          account.id,
          linesHex,
          2,
        );
      },
    );

    test('should_keep_the_record_as_it_was_when_the_same_record_is_saved'
        '_again', () async {
      // Arrange
      final record = ProgressMother.record(score: 100, at: date);
      final persistence = PersistenceTestApi()
          .givenTheActiveProfileIs(account)
          .givenTheProgressWasSaved(account.id, linesHex, record)
          .givenTheRecordWasSynced(account.id, linesHex);

      // Act
      await persistence.whenTheProgressIsSaved(account.id, linesHex, record);

      // Assert
      await persistence.thenTheRecordIsAtRevision(
        account.id,
        linesHex,
        1,
        pending: false,
      );
    });

    test('should_store_the_new_record_when_a_record_is_saved_again', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheActiveProfileIs(account)
          .givenTheProgressWasSaved(
            account.id,
            linesHex,
            ProgressMother.record(score: 100),
          );

      // Act
      await persistence.whenTheProgressIsSaved(
        account.id,
        linesHex,
        ProgressMother.record(score: 250, at: later),
      );

      // Assert
      await persistence.thenTheStoredProgressIs(
        account.id,
        linesHex,
        ProgressMother.record(score: 250, at: later),
      );
    });

    test(
      'should_keep_the_revision_of_an_unchanged_level_when_saving_levels',
      () async {
        // Arrange: level 1 was saved and sent.
        final firstAttempt = ProgressMother.attempt(
          moves: 4,
          stars: 2,
          timeMs: 30000,
        );
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              account.id,
              fitHex,
              ProgressMother.levels({'fit-hex-001': firstAttempt}),
            )
            .givenTheLevelWasSynced('fit-hex-001', profile: account.id);

        // Act: level 1 stays identical, level 2 is new.
        await persistence.whenTheProgressIsSaved(
          account.id,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': firstAttempt,
            'fit-hex-002': ProgressMother.attempt(stars: 3, at: later),
          }),
        );

        // Assert
        await persistence.thenTheLevelIsAtRevision(
          'fit-hex-001',
          1,
          pending: false,
          profile: account.id,
        );
      },
    );

    test(
      'should_increment_the_revision_of_a_level_when_its_attempt_changes',
      () async {
        // Arrange: level 1 was saved and sent.
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              account.id,
              fitHex,
              ProgressMother.levels({
                'fit-hex-001': ProgressMother.attempt(moves: 4, stars: 2),
              }),
            )
            .givenTheLevelWasSynced('fit-hex-001', profile: account.id);

        // Act: a better attempt at level 1.
        await persistence.whenTheProgressIsSaved(
          account.id,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': ProgressMother.attempt(stars: 3, at: later),
          }),
        );

        // Assert
        await persistence.thenTheLevelIsAtRevision(
          'fit-hex-001',
          2,
          pending: true,
          profile: account.id,
        );
      },
    );

    test('should_mark_a_new_level_pending_when_saving_levels', () async {
      // Arrange: level 1 was saved and sent.
      final firstAttempt = ProgressMother.attempt(
        moves: 4,
        stars: 2,
        timeMs: 30000,
      );
      final persistence = PersistenceTestApi()
          .givenTheActiveProfileIs(account)
          .givenTheProgressWasSaved(
            account.id,
            fitHex,
            ProgressMother.levels({'fit-hex-001': firstAttempt}),
          )
          .givenTheLevelWasSynced('fit-hex-001', profile: account.id);

      // Act: level 2 is new.
      await persistence.whenTheProgressIsSaved(
        account.id,
        fitHex,
        ProgressMother.levels({
          'fit-hex-001': firstAttempt,
          'fit-hex-002': ProgressMother.attempt(stars: 3, at: later),
        }),
      );

      // Assert
      await persistence.thenTheLevelIsAtRevision(
        'fit-hex-002',
        1,
        pending: true,
        profile: account.id,
      );
    });
  });

  group('D-156', () {
    // The tie between two equal attempts goes to the oldest date, so the
    // date is part of the result and a new one has to be sent.
    test(
      'should_increment_the_revision_of_a_level_when_only_its_date_changes',
      () async {
        // Arrange: level 1 was saved and sent.
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              account.id,
              fitHex,
              ProgressMother.levels({
                'fit-hex-001': ProgressMother.attempt(
                  moves: 4,
                  stars: 2,
                  timeMs: 30000,
                ),
              }),
            )
            .givenTheLevelWasSynced('fit-hex-001', profile: account.id);

        // Act: the same attempt at level 1, with another date.
        await persistence.whenTheProgressIsSaved(
          account.id,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': ProgressMother.attempt(
              moves: 4,
              stars: 2,
              timeMs: 30000,
              at: later,
            ),
          }),
        );

        // Assert
        await persistence.thenTheLevelIsAtRevision(
          'fit-hex-001',
          2,
          pending: true,
          profile: account.id,
        );
      },
    );
  });

  group('RNF-35', () {
    test(
      'should_cascade_delete_progress_when_owning_profile_is_deleted',
      () async {
        // Arrange
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheProgressWasSaved(
              account.id,
              linesHex,
              ProgressMother.record(),
            )
            .givenTheProgressWasSaved(
              account.id,
              fitHex,
              ProgressMother.levels({
                'fit-hex-001': ProgressMother.attempt(stars: 3),
              }),
            );

        // Act
        await persistence.whenTheProfileIsRemoved(account.id);

        // Assert
        await persistence.thenNoProgressIsLeftFor(account.id);
      },
    );

    test(
      'should_throw_persistence_exception_when_saving_for_missing_profile',
      () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTheProgressWasSaved(
          ProfileId.guest,
          linesHex,
          ProgressMother.record(score: 50),
        );

        // Act
        await persistence.whenTheProgressIsSaved(
          const ProfileId('missing'),
          linesHex,
          ProgressMother.record(score: 999),
        );

        // Assert
        persistence.thenItFailsWithAPersistenceException();
        await persistence.thenTheStoredProgressIs(
          ProfileId.guest,
          linesHex,
          ProgressMother.record(score: 50),
        );
      },
    );

    test(
      'should_roll_back_whole_transaction_when_a_level_write_fails',
      () async {
        // Arrange: the second level fails after the first was written.
        final persistence = PersistenceTestApi()
            .givenTheDatabaseRejectsTheLevel('fit-hex-bad');

        // Act
        await persistence.whenTheProgressIsSaved(
          ProfileId.guest,
          fitHex,
          ProgressMother.levels({
            'fit-hex-001': ProgressMother.attempt(stars: 3),
            'fit-hex-bad': ProgressMother.attempt(moves: 4, stars: 2),
          }),
        );

        // Assert
        persistence.thenItFailsWithAPersistenceException();
        await persistence.thenNothingIsStoredFor(ProfileId.guest, fitHex);
      },
    );
  });

  group('D-225', () {
    test('should_read_every_game_and_shape_of_the_profile_only_when_it_reads'
        '_all_its_progress', () async {
      // Arrange
      final record = ProgressMother.record(score: 1240, at: date);
      final levels = ProgressMother.levels({
        'sort-hex-001': ProgressMother.attempt(moves: 7, at: date),
        'sort-hex-002': ProgressMother.attempt(moves: 9, at: later),
      });
      final persistence = PersistenceTestApi()
          .givenTheProgressWasSaved(ProfileId.guest, linesHex, record)
          .givenTheProgressWasSaved(ProfileId.guest, sortHex, levels)
          .givenTheActiveProfileIs(account)
          .givenTheProgressWasSaved(account.id, mergeHex, record);

      // Act
      await persistence.whenAllTheProgressIsRead(ProfileId.guest);

      // Assert
      persistence.thenAllTheProgressReadIs({linesHex: record, sortHex: levels});
    });

    test('should_read_one_query_per_table_when_it_reads_several_games_and'
        '_shapes', () async {
      // Arrange
      final record = ProgressMother.record(score: 1240, at: date);
      final levels = ProgressMother.levels({
        'sort-hex-001': ProgressMother.attempt(moves: 7, at: date),
      });
      final persistence = PersistenceTestApi()
          .givenTheProgressWasSaved(ProfileId.guest, linesHex, record)
          .givenTheProgressWasSaved(ProfileId.guest, mergeHex, record)
          .givenTheProgressWasSaved(ProfileId.guest, sortHex, levels);

      // Act
      await persistence.whenAllTheProgressIsRead(ProfileId.guest);

      // Assert
      persistence
        ..thenAllTheProgressReadIs({
          linesHex: record,
          mergeHex: record,
          sortHex: levels,
        })
        ..thenTheDatabaseWasReadWith(2);
    });

    test('should_read_nothing_when_the_profile_has_no_progress', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheProgressWasSaved(
        ProfileId.guest,
        linesHex,
        ProgressMother.record(at: date),
      );

      // Act
      await persistence.whenAllTheProgressIsRead(account.id);

      // Assert
      persistence.thenAllTheProgressReadIs({});
    });
  });

  group('D-226', () {
    test('should_forget_only_that_game_and_shape_of_the_profile_when_it_is'
        '_removed', () async {
      // Arrange
      final record = ProgressMother.record(at: date);
      final levels = ProgressMother.levels({
        'sort-hex-001': ProgressMother.attempt(at: date),
      });
      final persistence = PersistenceTestApi()
          .givenTheProgressWasSaved(ProfileId.guest, linesHex, record)
          .givenTheProgressWasSaved(ProfileId.guest, linesSquare, record)
          .givenTheProgressWasSaved(ProfileId.guest, sortHex, levels)
          .givenTheActiveProfileIs(account)
          .givenTheProgressWasSaved(account.id, linesHex, record);

      // Act
      await persistence.whenTheProgressIsRemoved(ProfileId.guest, linesHex);

      // Assert
      await persistence.thenNothingIsStoredFor(ProfileId.guest, linesHex);
      await persistence.thenTheStoredProgressIs(
        ProfileId.guest,
        linesSquare,
        record,
      );
      await persistence.thenTheStoredProgressIs(account.id, linesHex, record);
    });

    test('should_forget_every_level_of_the_game_when_it_is_removed', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheProgressWasSaved(
        ProfileId.guest,
        sortHex,
        ProgressMother.levels({
          'sort-hex-001': ProgressMother.attempt(at: date),
          'sort-hex-002': ProgressMother.attempt(at: later),
        }),
      );

      // Act
      await persistence.whenTheProgressIsRemoved(ProfileId.guest, sortHex);

      // Assert
      await persistence.thenNothingIsStoredFor(ProfileId.guest, sortHex);
    });
  });
}
