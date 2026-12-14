import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/settings_repository_test_api.dart';

void main() {
  group('RN-COM-110', () {
    test('should_read_no_choice_when_nothing_was_saved', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreRead();

      // Assert
      preferences.thenTheSettingsReadAre(SettingsMother.untouched());
    });

    test('should_keep_the_language_when_the_app_opens_again', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreSavedAndReadAgain(
        SettingsMother.inLanguage(AppLanguage.en),
      );

      // Assert
      preferences.thenTheSettingsReadAre(
        SettingsMother.inLanguage(AppLanguage.en),
      );
    });

    test('should_read_no_choice_when_the_stored_language_is_unknown', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi().givenTheStoredLanguageIs(
        'fr',
      );

      // Act
      await preferences.whenTheSettingsAreRead();

      // Assert
      preferences.thenTheSettingsReadAre(SettingsMother.untouched());
    });

    test('should_throw_a_persistence_error_when_reading_fails', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi().givenThePlatformFails();

      // Act
      await preferences.whenTheSettingsAreRead();

      // Assert
      preferences.thenAPersistenceErrorIsThrown();
    });

    test('should_throw_a_persistence_error_when_saving_fails', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi().givenThePlatformFails();

      // Act
      await preferences.whenTheSettingsAreSaved(
        SettingsMother.inLanguage(AppLanguage.es),
      );

      // Assert
      preferences.thenAPersistenceErrorIsThrown();
    });
  });

  group('RN-COM-111', () {
    test('should_keep_the_music_off_when_the_app_opens_again', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreSavedAndReadAgain(
        SettingsMother.withAudio(musicOn: false),
      );

      // Assert
      preferences.thenTheSettingsReadAre(
        SettingsMother.withAudio(musicOn: false),
      );
    });

    test(
      'should_have_both_sounds_on_when_only_the_language_was_saved',
      () async {
        // Arrange
        final preferences = SettingsRepositoryTestApi()
            .givenTheStoredLanguageIs('en');

        // Act
        await preferences.whenTheSettingsAreRead();

        // Assert
        preferences.thenTheSettingsReadAre(
          SettingsMother.withAudio(language: AppLanguage.en),
        );
      },
    );

    test('should_keep_the_audio_choices_when_the_app_opens_again', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreSavedAndReadAgain(
        SettingsMother.withAudio(soundEffectsOn: false),
      );

      // Assert
      preferences.thenTheSettingsReadAre(
        SettingsMother.withAudio(soundEffectsOn: false),
      );
    });

    test(
      'should_throw_a_persistence_error_when_a_switch_cannot_be_saved',
      () async {
        // Arrange
        final preferences = SettingsRepositoryTestApi().givenThePlatformFails();

        // Act
        await preferences.whenTheSettingsAreSaved(
          SettingsMother.withAudio(musicOn: false),
        );

        // Assert
        preferences.thenAPersistenceErrorIsThrown();
      },
    );
  });

  group('RN-TOP-30', () {
    test('should_keep_the_cell_shape_when_the_app_opens_again', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreSavedAndReadAgain(
        SettingsMother.withCellShape('square'),
      );

      // Assert
      preferences.thenTheSettingsReadAre(
        SettingsMother.withCellShape('square'),
      );
    });
  });

  group('RN-COM-117', () {
    test('should_keep_the_symbols_hidden_when_the_app_opens_again', () async {
      // Arrange
      final preferences = SettingsRepositoryTestApi();

      // Act
      await preferences.whenTheSettingsAreSavedAndReadAgain(
        SettingsMother.withHiddenTileSymbols(),
      );

      // Assert
      preferences.thenTheSettingsReadAre(
        SettingsMother.withHiddenTileSymbols(),
      );
    });
  });
}
