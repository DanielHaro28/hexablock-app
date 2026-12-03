import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-110', () {
    test('should_use_spanish_when_the_system_language_is_spanish', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'es');

      // Assert
      settings.thenTheAppIsIn(AppLanguage.es);
    });

    test('should_use_english_when_the_system_language_is_english', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'en');

      // Assert
      settings.thenTheAppIsIn(AppLanguage.en);
    });

    test('should_use_english_when_the_system_language_is_another', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'fr');

      // Assert
      settings.thenTheAppIsIn(AppLanguage.en);
    });

    test('should_use_english_when_the_system_names_no_language', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheAppOpens();

      // Assert
      settings.thenTheAppIsIn(AppLanguage.en);
    });

    test('should_keep_the_chosen_language_when_the_app_opens_again', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.inLanguage(AppLanguage.es),
      );

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'en');

      // Assert
      settings.thenTheAppIsIn(AppLanguage.es);
    });

    test('should_save_nothing_when_the_player_never_chose', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'es');

      // Assert
      settings.thenTheSavedSettingsAre(SettingsMother.untouched());
    });

    test('should_let_the_storage_error_through_when_reading_fails', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheAppOpens(systemLanguageCode: 'es');

      // Assert
      settings.thenTheStorageErrorComesThrough();
    });
  });
}
