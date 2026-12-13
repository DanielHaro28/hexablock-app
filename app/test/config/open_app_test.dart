import 'package:flutter_test/flutter_test.dart';

import '../support/open_app_test_api.dart';

void main() {
  group('PRG-05', () {
    test('should_open_the_app_when_the_device_can_be_read', () async {
      // Arrange
      final device = OpenAppTestApi();

      // Act
      await device.whenTheAppIsOpened();

      // Assert
      await device.thenTheAppOpens();
    });

    test('should_not_open_the_app_when_the_database_is_damaged', () async {
      // Arrange
      final device = OpenAppTestApi().givenTheDatabaseIsDamaged();

      // Act
      await device.whenTheAppIsOpened();

      // Assert
      device.thenItCannotReadTheDevice();
      device.thenTheDatabaseWasNotTouched();
    });
  });
}
