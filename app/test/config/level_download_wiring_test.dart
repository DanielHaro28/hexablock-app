import 'package:flutter_test/flutter_test.dart';

import '../support/level_download_wiring_test_api.dart';
import '../support/level_json_mother.dart';

/// The download of levels as `registerDependencies` wires it (LVL-01):
/// the real client, gateway, validators, aspects and database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RN-COM-76', () {
    test('should_keep_only_the_valid_levels_when_the_server_publishes_a_broken_one', () async {
      // Arrange
      final download = LevelDownloadWiringTestApi().givenTheServerPublishes([
        LevelJsonMother.sortHex007(),
        LevelJsonMother.sortHex008WithAStackOutsideTheBoard(),
      ]);

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      await download.thenTheDownloadedLevelsAre(['sort-hex-007']);
      download.thenTheDownloadReports(added: 1, skipped: 1);
    });
  });

  group('D-200', () {
    test('should_log_what_was_added_and_skipped_when_in_development', () async {
      // Arrange
      final download = LevelDownloadWiringTestApi().givenTheServerPublishes([
        LevelJsonMother.sortHex007(),
        LevelJsonMother.sortAny001WithVariant('palette', ['red']),
      ]);

      // Act
      await download.whenTheLevelsAreDownloaded();

      // Assert
      download.thenTheLogSays(added: 1, skipped: 1);
    });
  });

  group('D-207', () {
    test(
      'should_fail_as_without_connection_when_the_build_has_no_api_base_url',
      () async {
        // Arrange
        final download = LevelDownloadWiringTestApi()
            .givenTheBuildHasNoApiBaseUrl();

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download
          ..thenTheDownloadFailsAsWithoutConnection()
          ..thenNoRequestWentOut();
        await download.thenTheBundledLevelsAreStillThere();
      },
    );
  });

  group('D-162', () {
    test(
      'should_retry_twice_when_the_download_fails_for_the_network',
      () async {
        // Arrange
        final download = LevelDownloadWiringTestApi()
            .givenTheBuildHasNoApiBaseUrl();

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download.thenTheDownloadWasTried(3);
      },
    );

    test(
      'should_keep_the_levels_when_the_server_answers_on_the_third_try',
      () async {
        // Arrange
        final download = LevelDownloadWiringTestApi()
            .givenTheServerFailsFirst(2)
            .givenTheServerPublishes([LevelJsonMother.sortHex007()]);

        // Act
        await download.whenTheLevelsAreDownloaded();

        // Assert
        download
          ..thenTheDownloadWasTried(3)
          ..thenTheDownloadReports(added: 1, skipped: 0);
      },
    );
  });
}
