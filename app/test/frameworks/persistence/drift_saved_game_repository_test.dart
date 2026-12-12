import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/persistence_test_api.dart';

/// `DriftSavedGameRepository` keeps one saved game per game on the device,
/// the last save wins and a deletion goes after any save (RN-COM-33,
/// RN-COM-35, D-110); a write that fails stays pending and only warns
/// (D-172).
void main() {
  const lines = GameKey('hexa-lines', 'hex');
  const merge = GameKey('hexa-merge', 'hex');

  group('RN-COM-33', () {
    test('should_load_the_last_game_saved_when_saved_twice', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'first')
          .givenTheGameWasSaved(lines, 'second')
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs('second');
    });

    test('should_keep_one_game_per_key_when_saving_two_games', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheGameWasSaved(merge, 'merge')
          .givenTheWritesFinished();

      // Act: the game saved first, so the last one saved cannot pass for it.
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs('lines');
    });

    test(
      'should_find_no_saved_game_when_only_another_profile_has_one',
      () async {
        // Arrange
        final account = Profile(
          id: const ProfileId('user-1'),
          kind: ProfileKind.account,
          createdAt: DateTime.utc(2026, 12, 5),
        );
        final persistence = PersistenceTestApi()
            .givenTheActiveProfileIs(account)
            .givenTheAccountSavedAGame(account.id, lines, 'lines')
            .givenTheWritesFinished();

        // Act
        await persistence.whenTheGameIsLoaded(lines);

        // Assert
        persistence.thenTheLoadedGameIs(null);
        await persistence.thenTheGuestHasASavedGame(exists: false);
      },
    );

    test('should_load_the_game_when_the_app_is_reopened', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheAppIsReopened();

      // Assert
      await persistence.thenTheDeviceStoresTheGame(lines, 'lines');
      await persistence.thenTheGuestHasASavedGame(exists: true);
    });

    test('should_keep_the_history_and_time_when_the_game_has_them', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSavedWithItsHistory(
            merge,
            'now',
            undo: ['before'],
            redo: ['after'],
            activeTime: const Duration(seconds: 90),
          )
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(merge);

      // Assert
      persistence.thenTheLoadedHistoryIs(
        undo: ['before'],
        redo: ['after'],
        activeTime: const Duration(seconds: 90),
      );
    });
  });

  group('RN-POD-22', () {
    test('should_keep_the_rescue_offer_when_the_game_is_loaded', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines', inRescue: true)
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedRescueFlagIs(true);
    });

    test('should_load_a_game_saved_before_rescue_as_normal_play', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheDeviceStoresARow(
        lines,
        stateJson: '{"state":{"text":"lines"},"undo":null,"activeTimeMs":null}',
      );

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedRescueFlagIs(false);
    });
  });

  group('RN-COM-35', () {
    test('should_load_nothing_when_the_game_was_deleted', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheWritesFinished()
          .givenTheGameWasDeleted(lines)
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs(null);
      await persistence.thenTheDeviceStoresTheGame(lines, null);
      await persistence.thenTheGuestHasASavedGame(exists: false);
    });
  });

  group('D-218', () {
    test('should_contain_the_game_when_it_is_stored', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheWritesFinished();

      // Act
      await persistence.whenItIsAskedWhetherItContains(lines);

      // Assert
      persistence.thenItContainsTheGame(true);
    });

    test('should_not_contain_the_game_when_another_one_is_stored', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(merge, 'merge')
          .givenTheWritesFinished();

      // Act
      await persistence.whenItIsAskedWhetherItContains(lines);

      // Assert
      persistence.thenItContainsTheGame(false);
    });

    test('should_contain_the_game_when_its_write_is_pending', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasSaved(lines, 'pending');

      // Act
      await persistence.whenItIsAskedWhetherItContains(lines);

      // Assert
      persistence.thenItContainsTheGame(true);
    });

    test('should_not_contain_the_game_when_its_removal_is_pending', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'finished')
          .givenTheWritesFinished()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasDeleted(lines);

      // Act
      await persistence.whenItIsAskedWhetherItContains(lines);

      // Assert
      persistence.thenItContainsTheGame(false);
    });
  });

  group('D-172', () {
    test('should_only_warn_with_the_error_type_when_a_write_fails', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheSavedGameWritesFail();

      // Act
      await persistence.whenTheGameIsSaved(lines, 'lines');

      // Assert: nothing thrown, and nothing private in the log.
      persistence.thenTheWarningsCarryOnlyTheErrorType();
      await persistence.thenTheDeviceStoresTheGame(lines, null);
    });

    test('should_write_the_failed_game_when_flushed_later', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheSavedGameWritesSucceedAgain();

      // Act
      await persistence.whenTheSavedGamesAreFlushed();

      // Assert
      await persistence.thenTheDeviceStoresTheGame(lines, 'lines');
    });

    test('should_write_only_the_newer_game_when_one_failed', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasSaved(lines, 'older')
          .givenTheSavedGameWritesSucceedAgain()
          .givenTheGameWasSaved(lines, 'newer');

      // Act
      await persistence.whenTheSavedGamesAreFlushed();

      // Assert
      await persistence.thenTheDeviceStoresTheGame(lines, 'newer');
    });

    test('should_fail_the_flush_and_write_the_rest_when_one_fails', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheSavedGameWritesFail(lines)
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheGameWasSaved(merge, 'merge');

      // Act
      await persistence.whenTheSavedGamesAreFlushed();

      // Assert
      persistence.thenItFailsWithAPersistenceException();
      await persistence.thenTheDeviceStoresTheGame(merge, 'merge');
      await persistence.thenTheDeviceStoresTheGame(lines, null);
    });

    test('should_load_the_pending_game_when_its_write_failed', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasSaved(lines, 'pending');

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      persistence.thenTheLoadedGameIs('pending');
      await persistence.thenTheGuestHasASavedGame(exists: true);
    });

    test('should_load_nothing_when_the_removal_is_pending', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'finished')
          .givenTheWritesFinished()
          .givenTheSavedGameWritesFail()
          .givenTheGameWasDeleted(lines);

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert: the row is still there, but it is not offered.
      persistence.thenTheLoadedGameIs(null);
      await persistence.thenTheGuestHasASavedGame(exists: false);
      await persistence.thenTheDeviceStoresTheGame(lines, 'finished');
    });
  });

  group('ARQ-04 §8', () {
    test(
      'should_restore_the_game_when_the_codec_supports_its_version',
      () async {
        // Arrange
        final persistence = PersistenceTestApi()
            .givenTheCodecCanReadVersionOne()
            .givenTheDeviceStoresARow(
              lines,
              stateJson:
                  '{"state":{"text":"saved"},"undo":null,"activeTimeMs":null}',
              codecVersion: 1,
            );

        // Act
        await persistence.whenTheGameIsLoaded(lines);

        // Assert
        persistence.thenTheLoadedGameIs('saved');
      },
    );

    test('should_keep_the_newer_game_when_saved_while_discarding', () async {
      // Arrange
      final persistence = PersistenceTestApi().givenTheDeviceStoresARow(
        lines,
        stateJson: 'secret-state',
      );

      // Act
      await persistence.whenTheGameIsSavedWhileItIsLoaded(lines, 'newer');

      // Assert
      await persistence.thenTheDeviceStoresTheGame(lines, 'newer');
    });

    for (final (name, stateJson, version) in [
      ('another_codec_version_wrote_it', '{"state":{"text":"old"}}', 2),
      ('it_is_not_json', 'secret-state', 1),
      (
        'its_rescue_flag_is_invalid',
        '{"state":{"text":"lines"},"undo":null,"activeTimeMs":null,"inRescue":42}',
        1,
      ),
      (
        'its_state_cannot_be_read',
        '{"state":{"secret-state":1},"undo":null,"activeTimeMs":null}',
        1,
      ),
    ]) {
      test('should_discard_the_game_when_$name', () async {
        // Arrange
        final persistence = PersistenceTestApi().givenTheDeviceStoresARow(
          lines,
          stateJson: stateJson,
          codecVersion: version,
        );

        // Act
        await persistence.whenTheGameIsLoaded(lines);

        // Assert
        persistence.thenTheLoadedGameIs(null);
        persistence.thenTheWarningsCarryOnlyTheErrorType();
        await persistence.thenTheGuestHasASavedGame(exists: false);
      });
    }
  });

  group('RN-TOP-31', () {
    test('should_say_the_shape_of_the_saved_game_when_it_is_stored', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheAppIsReopened();

      // Assert
      await persistence.thenTheGuestsSavedShapeIs('hex');
    });

    test('should_say_no_shape_when_the_saved_game_was_deleted', () async {
      // Arrange
      final persistence = PersistenceTestApi()
          .givenTheGameWasSaved(lines, 'lines')
          .givenTheWritesFinished()
          .givenTheGameWasDeleted(lines)
          .givenTheWritesFinished();

      // Act
      await persistence.whenTheGameIsLoaded(lines);

      // Assert
      await persistence.thenTheGuestsSavedShapeIs(null);
    });
  });
}
