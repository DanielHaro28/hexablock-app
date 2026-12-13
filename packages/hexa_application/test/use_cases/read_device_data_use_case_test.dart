import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('PRG-05', () {
    test('should_read_the_settings_when_the_device_can_be_read', () async {
      // Arrange
      const kept = Settings(language: AppLanguage.en, musicOn: false);
      final device = DeviceDataTestApi().givenTheDeviceKeeps(kept);

      // Act
      await device.whenTheAppReadsTheDevice();

      // Assert
      device.thenItReads(kept);
    });

    test('should_fail_when_the_settings_cannot_be_read', () async {
      // Arrange
      final device = DeviceDataTestApi().givenTheSettingsCannotBeRead();

      // Act
      await device.whenTheAppReadsTheDevice();

      // Assert
      device.thenTheReadFails();
    });

    test('should_fail_when_the_progress_cannot_be_read', () async {
      // Arrange
      final device = DeviceDataTestApi().givenTheProgressCannotBeRead();

      // Act
      await device.whenTheAppReadsTheDevice();

      // Assert
      device.thenTheReadFails();
    });

    test('should_fail_when_the_theme_cannot_be_read', () async {
      // Arrange
      final device = DeviceDataTestApi().givenTheThemeCannotBeRead();

      // Act
      await device.whenTheAppReadsTheDevice();

      // Assert
      device.thenTheReadFails();
    });
  });
}
