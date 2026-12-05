import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/level_select_cubit_test_api.dart';

void main() {
  final three = [
    LevelMother.level(id: 'lvl-001', order: 1),
    LevelMother.level(id: 'lvl-002', order: 2),
    LevelMother.level(id: 'lvl-003', order: 3),
  ];

  group('RN-HS-72', () {
    test(
      'should_show_every_level_with_its_status_when_the_screen_opens',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels(three)
            .givenTheActiveProfileCompleted({'lvl-001'});

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen
          ..thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002', 'lvl-003'])
          ..thenTheLevelIsShownAs('lvl-001', LevelStatus.completed)
          ..thenTheLevelIsShownAs('lvl-002', LevelStatus.available)
          ..thenTheLevelIsShownAs('lvl-003', LevelStatus.locked)
          ..thenTheProgressIs(completed: 1, total: 3);
      },
    );

    test(
      'should_offer_the_first_level_not_completed_when_the_screen_opens',
      () async {
        // Arrange: "Play level 2".
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels(three)
            .givenTheActiveProfileCompleted({'lvl-001'});

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen.thenTheLevelToPlayIs('lvl-002');
      },
    );

    test('should_offer_the_last_level_when_every_level_is_completed', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi()
          .givenTheLevels(three)
          .givenTheActiveProfileCompleted({'lvl-001', 'lvl-002', 'lvl-003'});

      // Act
      await screen.whenTheLevelsAreShown();

      // Assert
      screen.thenTheLevelToPlayIs('lvl-003');
    });

    test('should_offer_no_level_when_the_game_has_none', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi();

      // Act
      await screen.whenTheLevelsAreShown();

      // Assert
      screen.thenThereIsNoLevelToPlay();
    });

    test('should_play_a_completed_level_when_the_player_selects_it', () async {
      // Arrange: a completed level can be played again (RN-HS-71).
      final screen = LevelSelectCubitTestApi()
          .givenTheLevels(three)
          .givenTheActiveProfileCompleted({'lvl-001'});

      // Act
      await screen.whenThePlayerSelects('lvl-001');

      // Assert
      screen.thenTheLevelToPlayIs('lvl-001');
    });
  });

  group('RN-COM-73', () {
    test(
      'should_keep_the_level_to_play_when_the_player_taps_a_locked_one',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi().givenTheLevels(three);

        // Act
        await screen.whenThePlayerSelects('lvl-003');

        // Assert
        screen.thenTheLevelToPlayIs('lvl-001');
      },
    );
  });

  group('RF-02', () {
    for (final (completed, expected) in [
      ({'lvl-001', 'lvl-002'}, false),
      ({'lvl-001', 'lvl-002', 'lvl-003'}, true),
    ]) {
      test('should_${expected ? '' : 'not_'}say_every_level_is_completed'
          '_when_${completed.length}_of_3_are_completed', () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels(three)
            .givenTheActiveProfileCompleted(completed);

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen.thenEveryLevelIsCompleted(expected: expected);
      });
    }

    test('should_keep_showing_the_levels_when_they_are_read_again', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi().givenTheLevels(three);

      // Act
      await screen.whenTheLevelsAreReadAgain();

      // Assert
      screen.thenTheLevelsWereNeverHidden();
    });
  });

  group('RNF-35', () {
    test('should_say_the_levels_cannot_be_shown_when_reading_fails', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi().givenTheLevelsCannotBeRead();

      // Act
      await screen.whenTheLevelsAreShown();

      // Assert
      screen.thenTheLevelsCouldNotBeShown();
    });
  });

  group('LVL-01', () {
    test('should_show_the_new_levels_when_the_server_published_them', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi()
          .givenTheLevels([three[0]])
          .givenTheServerPublishes([three[1], three[2]]);

      // Act
      await screen.whenTheLevelsAreShown();

      // Assert
      screen.thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002', 'lvl-003']);
    });

    test(
      'should_show_the_levels_on_the_device_before_the_download_ends',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0]])
            .givenTheDeviceDownloaded([three[1]])
            .givenTheServerPublishes([three[2]]);

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen.thenTheScreenFirstShowed(['lvl-001', 'lvl-002']);
      },
    );

    test('should_show_the_bundled_and_downloaded_levels_when_there_is_no_'
        'connection', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi()
          .givenTheLevels([three[0]])
          .givenTheDeviceDownloaded([three[1]])
          .givenTheServerPublishes([three[2]])
          .givenThereIsNoConnection();

      // Act
      await screen.whenTheLevelsAreShown();

      // Assert
      screen.thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002']);
    });

    test(
      'should_keep_the_level_the_player_chose_when_new_levels_arrive',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0], three[1]])
            .givenTheActiveProfileCompleted({'lvl-001'})
            .givenTheServerPublishes([three[2]]);

        // Act
        await screen.whenThePlayerSelectsDuringTheDownload('lvl-001');

        // Assert
        screen
          ..thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002', 'lvl-003'])
          ..thenTheLevelToPlayIs('lvl-001');
      },
    );

    test(
      'should_offer_the_new_level_when_every_level_before_was_completed',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0], three[1]])
            .givenTheActiveProfileCompleted({'lvl-001', 'lvl-002'})
            .givenTheServerPublishes([three[2]]);

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen.thenTheLevelToPlayIs('lvl-003');
      },
    );

    test(
      'should_show_the_levels_kept_when_the_connection_drops_halfway',
      () async {
        // Arrange: the first page is kept before the second one fails.
        final screen = LevelSelectCubitTestApi().givenTheLevels([
          three[0],
        ]).givenTheConnectionDropsAfterAFullPage();

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        screen.thenTheScreenShowsThisManyLevels(1 + LevelPage.maxLevels);
      },
    );

    test(
      'should_emit_nothing_when_the_screen_closed_during_the_download',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0]])
            .givenTheServerPublishes([three[1]]);

        // Act
        await screen.whenThePlayerLeavesDuringTheDownload();

        // Assert
        screen.thenNothingWasShownAfterLeaving();
      },
    );

    test(
      'should_read_the_levels_once_when_the_server_published_nothing_new',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi().givenTheLevels([
          three[0],
          three[1],
        ]);

        // Act
        await screen.whenTheLevelsAreShown();

        // Assert
        await screen.thenTheLevelsWereShownOnce();
        screen.thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002']);
      },
    );

    test(
      'should_download_once_when_the_levels_are_loaded_twice_at_once',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0]])
            .givenTheServerPublishes([three[1]]);

        // Act
        await screen.whenTheLevelsAreLoadedTwiceAtOnce();

        // Assert
        screen
          ..thenTheServerWasAskedFor(1)
          ..thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002']);
      },
    );

    test('should_show_the_new_progress_when_the_player_comes_back_during_the_'
        'download', () async {
      // Arrange
      final screen = LevelSelectCubitTestApi().givenTheLevels([
        three[0],
        three[1],
      ]);

      // Act
      await screen.whenThePlayerCompletesDuringTheDownload('lvl-001');

      // Assert
      screen.thenTheLevelIsShownAs('lvl-001', LevelStatus.completed);
    });

    test(
      'should_keep_the_levels_shown_when_reading_them_again_fails',
      () async {
        // Arrange
        final screen = LevelSelectCubitTestApi()
            .givenTheLevels([three[0], three[1]])
            .givenTheServerPublishes([three[2]]);

        // Act
        await screen.whenTheDeviceFailsDuringTheDownload();

        // Assert
        screen.thenTheScreenShowsTheLevels(['lvl-001', 'lvl-002']);
      },
    );
  });
}
