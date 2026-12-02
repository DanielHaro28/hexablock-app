import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/settings_cubit_test_api.dart';

void main() {
  group('RN-COM-110', () {
    test('should_show_the_saved_language_when_loading', () async {
      // Arrange
      final settings = SettingsCubitTestApi().givenTheDeviceKeeps(
        SettingsMother.inLanguage(AppLanguage.en),
      );

      // Act
      await settings.whenTheSettingsAreLoaded();

      // Assert
      settings
        ..thenTheScreenShows(SettingsMother.inLanguage(AppLanguage.en))
        ..thenNoFailureIsShown();
    });

    test('should_follow_the_device_when_loading_fails', () async {
      // Arrange
      final settings = SettingsCubitTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheSettingsAreLoaded();

      // Assert
      settings
        ..thenTheScreenShows(SettingsMother.untouched())
        ..thenAStorageFailureIsShown();
    });

    test('should_show_the_new_language_when_it_is_chosen', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.es);

      // Assert
      settings.thenTheScreenShows(SettingsMother.inLanguage(AppLanguage.es));
    });

    test('should_keep_the_old_language_when_saving_fails', () async {
      // Arrange
      final settings = SettingsCubitTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.es);

      // Assert
      settings
        ..thenTheScreenShows(SettingsMother.untouched())
        ..thenAStorageFailureIsShown();
    });

    test('should_clear_the_failure_when_a_later_change_works', () async {
      // Arrange
      final settings = await SettingsCubitTestApi().givenAFailedChange();

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.en);

      // Assert
      settings.thenNoFailureIsShown();
    });
  });
}
