import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-77', () {
    test('should_keep_the_new_levels_when_it_never_downloaded', () async {
      // Arrange
      final download = LevelDownloadTestApi().givenThePageAfter(null, [
        LevelMother.level(id: 'lvl-001', order: 1),
        LevelMother.level(id: 'lvl-002', order: 2),
      ], next: 'c1');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheDownloadedLevelsAre(['lvl-001', 'lvl-002']);
      download.thenTheDownloadReports(added: 2, skipped: 0);
    });

    test(
      'should_ask_after_the_saved_cursor_when_it_downloaded_before',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenTheDeviceDownloaded([
              LevelMother.level(id: 'lvl-001', order: 1),
            ], cursor: 'c1')
            .givenThePageAfter(null, [
              LevelMother.level(id: 'lvl-001', order: 1),
            ], next: 'c1')
            .givenThePageAfter('c1', [
              LevelMother.level(id: 'lvl-002', order: 2),
            ], next: 'c2');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheDownloadedLevelsAre(['lvl-001', 'lvl-002']);
        download.thenTheDownloadReports(added: 1, skipped: 0);
      },
    );

    test('should_keep_the_next_cursor_when_the_page_is_empty', () async {
      // Arrange
      final download = LevelDownloadTestApi()
          .givenTheDeviceDownloaded(const [], cursor: 'c1')
          .givenThePageAfter('c1', const [], next: 'c2');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheCursorIs('c2');
      download.thenTheDownloadReports(added: 0, skipped: 0);
    });

    test('should_follow_the_next_page_when_a_page_is_full', () async {
      // Arrange
      final download = LevelDownloadTestApi()
          .givenAFullPageAfter(null, next: 'c1')
          .givenThePageAfter('c1', [
            LevelMother.level(id: 'lvl-101', order: 101),
          ], next: 'c2');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheNumberOfDownloadedLevelsIs(LevelPage.maxLevels + 1);
      await download.thenTheCursorIs('c2');
    });

    test(
      'should_follow_the_next_page_when_the_page_is_full_with_rejected_levels',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenAFullPageAfter(null, next: 'c1', rejected: 1)
            .givenThePageAfter('c1', const [], next: 'c2');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheCursorIs('c2');
        download.thenTheDownloadReports(
          added: LevelPage.maxLevels - 1,
          skipped: 1,
        );
      },
    );

    test(
      'should_keep_the_pages_already_kept_when_the_connection_drops',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenAFullPageAfter(null, next: 'c1')
            .givenTheConnectionDropsAfter('c1');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download.thenTheDownloadFailsForTheNetwork();
        await download.thenTheNumberOfDownloadedLevelsIs(LevelPage.maxLevels);
        await download.thenTheCursorIs('c1');
      },
    );
  });

  group('D-201', () {
    test(
      'should_stop_after_the_most_pages_when_the_server_never_ends',
      () async {
        // Arrange
        final download = LevelDownloadTestApi().givenAServerThatNeverEnds();

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheNumberOfDownloadedLevelsIs(
          DownloadLevelsUseCase.maxPages * LevelPage.maxLevels,
        );
        await download.thenTheCursorIs('p${DownloadLevelsUseCase.maxPages}');
      },
    );

    test('should_stop_when_the_server_gives_back_the_same_cursor', () async {
      // Arrange
      final download = LevelDownloadTestApi()
          .givenTheDeviceDownloaded(const [], cursor: 'c1')
          .givenAFullPageAfter('c1', next: 'c1');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      download.thenTheServerWasAskedFor(1);
      await download.thenTheNumberOfDownloadedLevelsIs(LevelPage.maxLevels);
      await download.thenTheCursorIs('c1');
    });

    test('should_save_nothing_when_the_page_only_brings_skipped_levels_and_the_'
        'same_cursor', () async {
      // Arrange
      final download = LevelDownloadTestApi()
          .givenTheDeviceDownloaded(const [], cursor: 'c1')
          .givenThePageAfter('c1', [
            LevelMother.level(id: 'lvl-001', order: 1),
          ], next: 'c1')
          .givenTheLevelsBreakTheirRules({'lvl-001'});

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      download
        ..thenTheDeviceSavedNothing()
        ..thenTheDownloadReports(added: 0, skipped: 1);
    });

    test(
      'should_save_nothing_when_the_page_is_empty_with_the_same_cursor',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenTheDeviceDownloaded(const [], cursor: 'c1')
            .givenThePageAfter('c1', const [], next: 'c1');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download.thenTheDeviceSavedNothing();
        await download.thenTheCursorIs('c1');
        download.thenTheDownloadReports(added: 0, skipped: 0);
      },
    );
  });

  group('RN-COM-72', () {
    test(
      'should_replace_the_level_when_the_server_raises_its_version',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenTheDeviceDownloaded([
              LevelMother.level(id: 'lvl-001', version: 1),
            ], cursor: 'c1')
            .givenThePageAfter('c1', [
              LevelMother.level(id: 'lvl-001', version: 2),
            ], next: 'c2');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheVersionOf('lvl-001', 2);
        download.thenTheDownloadReports(added: 1, skipped: 0);
      },
    );

    test('should_keep_the_level_when_the_server_sends_an_older_one', () async {
      // Arrange
      final download = LevelDownloadTestApi()
          .givenTheDeviceDownloaded([
            LevelMother.level(id: 'lvl-001', version: 3),
          ], cursor: 'c1')
          .givenThePageAfter('c1', [
            LevelMother.level(id: 'lvl-001', version: 2),
          ], next: 'c2');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheVersionOf('lvl-001', 3);
      download.thenTheDownloadReports(added: 0, skipped: 0);
    });
  });

  group('RN-COM-71', () {
    test(
      'should_skip_only_that_level_when_it_breaks_the_rules_of_its_variant',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenThePageAfter(null, [
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'lvl-002', order: 2),
            ], next: 'c1')
            .givenTheLevelsBreakTheirRules({'lvl-001'});

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheDownloadedLevelsAre(['lvl-002']);
        await download.thenTheCursorIs('c1');
        download.thenTheDownloadReports(added: 1, skipped: 1);
      },
    );

    test(
      'should_count_as_skipped_the_levels_that_break_the_contract',
      () async {
        // Arrange
        final download = LevelDownloadTestApi().givenThePageAfter(
          null,
          [LevelMother.level(id: 'lvl-001')],
          next: 'c1',
          rejected: 2,
        );

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheDownloadedLevelsAre(['lvl-001']);
        download.thenTheDownloadReports(added: 1, skipped: 2);
      },
    );
  });

  group('RN-COM-75', () {
    test(
      'should_skip_the_level_when_it_is_of_another_game_or_cell_shape',
      () async {
        // Arrange
        final download = LevelDownloadTestApi().givenThePageAfter(null, [
          LevelMother.level(id: 'lvl-001', game: 'other-game'),
          LevelMother.level(id: 'lvl-002', shape: 'other-shape'),
        ], next: 'c1');

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        await download.thenTheDownloadedLevelsAre([]);
        download.thenTheDownloadReports(added: 0, skipped: 2);
      },
    );

    test('should_keep_the_level_when_it_is_for_any_cell_shape', () async {
      // Arrange
      final download = LevelDownloadTestApi().givenThePageAfter(null, [
        LevelMother.level(id: 'lvl-001', shape: 'any'),
      ], next: 'c1');

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheDownloadedLevelsAre(['lvl-001']);
    });
  });

  group('D-200', () {
    test(
      'should_log_the_game_and_what_was_added_and_skipped_when_in_development',
      () async {
        // Arrange
        final download = LevelDownloadTestApi()
            .givenThePageAfter(null, [
              LevelMother.level(id: 'lvl-001', order: 1),
              LevelMother.level(id: 'lvl-002', order: 2),
            ], next: 'c1')
            .givenTheLevelsBreakTheirRules({'lvl-002'})
            .givenTheDownloadIsLoggedInDevelopment();

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download.thenTheDevelopmentLogSays(added: 1, skipped: 1);
      },
    );
  });
}
