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

  group('WEB-01 · storage recovery', () {
    test(
      'should_open_in_memory_when_retrying_without_saving_after_db_failure',
      () async {
        // Arrange
        final device = await OpenAppTestApi().givenOpeningPreviouslyFailed();

        // Act
        await device.whenTheAppIsOpenedWithoutSaving();

        // Assert
        await device.thenTheAppOpens();
        device.thenTheDatabaseWasNotTouched();
      },
    );
  });

  group('WEB-03 · API wiring', () {
    test(
      'should_use_online_api_client_when_api_base_url_is_configured',
      () async {
        // Arrange
        final device = OpenAppTestApi().givenApiBaseUrl(
          'https://api.example.com',
        );

        // Act
        await device.whenTheAppIsOpened();

        // Assert
        device.thenTheOnlineApiClientIsActive();
      },
    );

    test('should_use_offline_api_client_when_api_base_url_is_empty', () async {
      // Arrange
      final device = OpenAppTestApi().givenApiBaseUrl('');

      // Act
      await device.whenTheAppIsOpened();

      // Assert
      device.thenTheOfflineApiClientIsActive();
    });

    test('should_use_offline_api_client_when_opened_without_saving_even_with_base_url', () async {
      // Arrange
      final device = OpenAppTestApi().givenApiBaseUrl(
        'https://api.example.com',
      );

      // Act
      await device.whenTheAppIsOpenedWithoutSaving();

      // Assert
      device.thenTheOfflineApiClientIsActive();
    });
  });
}
