import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RN-COM-110', () {
    test('should_save_the_language_when_the_player_chooses_it', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.es);

      // Assert
      settings.thenTheSavedSettingsAre(
        SettingsMother.inLanguage(AppLanguage.es),
      );
    });

    test('should_answer_the_new_settings_when_the_language_changes', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.inLanguage(AppLanguage.es),
      );

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.en);

      // Assert
      settings.thenTheSettingsAre(SettingsMother.inLanguage(AppLanguage.en));
    });

    test('should_let_the_storage_error_through_when_saving_fails', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.es);

      // Assert
      settings.thenTheStorageErrorComesThrough();
    });
  });

  group('RN-COM-111', () {
    test('should_keep_the_effects_on_when_the_music_is_turned_off', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheMusicIsTurned(on: false);

      // Assert
      settings.thenTheSavedSettingsAre(
        SettingsMother.withAudio(musicOn: false),
      );
    });

    test('should_keep_the_music_on_when_the_effects_are_turned_off', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheSoundEffectsAreTurned(on: false);

      // Assert
      settings.thenTheSavedSettingsAre(
        SettingsMother.withAudio(soundEffectsOn: false),
      );
    });

    test('should_turn_the_music_on_again_when_the_player_asks', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.withAudio(musicOn: false),
      );

      // Act
      await settings.whenTheMusicIsTurned(on: true);

      // Assert
      settings.thenTheSettingsAre(SettingsMother.withAudio());
    });

    test('should_keep_the_audio_choices_when_the_language_changes', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.withAudio(soundEffectsOn: false, musicOn: false),
      );

      // Act
      await settings.whenTheLanguageIsChosen(AppLanguage.es);

      // Assert
      settings.thenTheSavedSettingsAre(
        SettingsMother.withAudio(
          soundEffectsOn: false,
          musicOn: false,
          language: AppLanguage.es,
        ),
      );
    });

    test('should_keep_the_language_when_the_music_is_turned_off', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.inLanguage(AppLanguage.es),
      );

      // Act
      await settings.whenTheMusicIsTurned(on: false);

      // Assert
      settings.thenTheSavedSettingsAre(
        SettingsMother.withAudio(musicOn: false, language: AppLanguage.es),
      );
    });
  });

  group('RN-COM-117', () {
    test('should_save_the_symbols_hidden_when_the_player_hides_them', () async {
      // Arrange
      final settings = SettingsTestApi();

      // Act
      await settings.whenTheTileSymbolsAreTurned(on: false);

      // Assert
      settings.thenTheSavedSettingsAre(SettingsMother.withHiddenTileSymbols());
    });

    test('should_keep_the_language_when_the_symbols_are_hidden', () async {
      // Arrange
      final settings = SettingsTestApi().givenTheDeviceKeeps(
        SettingsMother.inLanguage(),
      );

      // Act
      await settings.whenTheTileSymbolsAreTurned(on: false);

      // Assert
      settings.thenTheSettingsAre(
        SettingsMother.inLanguage().copyWith(tileSymbolsOn: false),
      );
    });
  });
}
