import 'package:flutter_test/flutter_test.dart';

import '../support/without_saving_test_api.dart';

void main() {
  group('RN-COM-114', () {
    test(
      'should_write_nothing_on_the_device_when_playing_without_saving',
      () async {
        // Arrange
        final device = WithoutSavingTestApi().givenTheDatabaseIsDamaged();
        await device.whenTheAppOpensWithoutSaving();

        // Act
        await device.whenEverythingThatWritesIsDone();

        // Assert
        await device.thenNothingWasWrittenOrSent();
        await device.thenTheAppKeepsInMemoryTheRecord(9000);
      },
    );

    test(
      'should_read_the_original_progress_when_the_app_is_opened_again',
      () async {
        // Arrange
        final device = WithoutSavingTestApi();
        await device.givenTheDeviceKeepsARecordOf(500);
        await device.whenTheAppOpensWithoutSaving();

        // Act
        await device.whenEverythingThatWritesIsDone();

        // Assert
        await device.thenNothingWasWrittenOrSent();
        await device.thenTheNextStartReadsTheRecord(500);
      },
    );
  });
}
