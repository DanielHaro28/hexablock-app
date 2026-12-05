import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  final now = ProgressMother.now;

  group('RN-COM-81', () {
    test(
      'should_start_and_play_a_game_without_a_session_when_playing_as_guest',
      () async {
        // Arrange
        final guest = GuestModeTestApi();

        // Act
        await guest.whenTheGuestStartsAndPlaysMove(0);

        // Assert
        guest
          ..thenThePreviewWasValid()
          ..thenTheMoveWasAccepted();
      },
    );

    test(
      'should_save_and_read_a_record_under_guest_when_no_session_exists',
      () async {
        // Arrange
        final guest = GuestModeTestApi();

        // Act
        await guest.whenTheGuestSavesAndReadsRecord(420);

        // Assert
        guest
          ..thenTheRecordReadIs(420)
          ..thenTheGuestProgressIs(ProgressMother.record(score: 420, at: now));
      },
    );

    test(
      'should_save_and_load_level_progress_under_guest_when_no_session_exists',
      () async {
        // Arrange
        final guest = GuestModeTestApi().givenTheLevels([
          LevelMother.level(id: 'lvl-001', order: 1),
          LevelMother.level(id: 'lvl-002', order: 2),
        ]);

        // Act
        await guest.whenTheGuestCompletesLevelAndLoadsLevels(
          'lvl-001',
          moves: 4,
          stars: 3,
          timeMs: 18000,
        );

        // Assert
        guest
          ..thenTheLevelStatusIs('lvl-001', LevelStatus.completed)
          ..thenTheLevelStatusIs('lvl-002', LevelStatus.available)
          ..thenTheGuestProgressIs(
            ProgressMother.levels({
              'lvl-001': ProgressMother.attempt(
                moves: 4,
                stars: 3,
                timeMs: 18000,
                at: now,
              ),
            }),
          );
      },
    );
  });

  group('RN-COM-107', () {
    test(
      'should_block_sync_without_running_it_when_no_session_exists',
      () async {
        // Arrange
        final guest = GuestModeTestApi();

        // Act
        await guest.whenTheGuestTriesToSync();

        // Assert
        guest.thenSyncWasBlockedWithoutRunning();
      },
    );

    test('should_keep_guest_progress_local_when_sync_is_blocked', () async {
      // Arrange
      final guest = GuestModeTestApi();

      // Act
      await guest.whenTheGuestSavesRecordThenTriesToSync(310);

      // Assert
      guest
        ..thenSyncWasBlockedWithoutRunning()
        ..thenTheGuestProgressIs(ProgressMother.record(score: 310, at: now));
    });
  });
}
