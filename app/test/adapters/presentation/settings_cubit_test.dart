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
        ..thenNoFailureIsShown();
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

  group('RN-COM-111', () {
    test('should_show_the_music_off_when_it_is_turned_off', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheMusicIsToggled();

      // Assert
      settings.thenTheScreenShows(SettingsMother.withAudio(musicOn: false));
    });

    test('should_show_the_effects_off_when_they_are_turned_off', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheSoundEffectsAreToggled();

      // Assert
      settings.thenTheScreenShows(
        SettingsMother.withAudio(soundEffectsOn: false),
      );
    });

    test('should_keep_both_choices_when_they_are_made_at_once', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenBothSoundsAreToggledAtOnce();

      // Assert
      settings.thenTheScreenShows(
        SettingsMother.withAudio(soundEffectsOn: false, musicOn: false),
      );
    });

    test('should_leave_the_music_on_when_it_is_tapped_twice_at_once', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheMusicIsToggledTwiceAtOnce();

      // Assert
      settings.thenTheScreenShows(SettingsMother.withAudio());
    });

    test('should_keep_the_change_when_it_is_made_while_loading', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheMusicIsToggledWhileLoading();

      // Assert
      settings.thenTheScreenShows(SettingsMother.withAudio(musicOn: false));
    });

    test('should_make_the_next_change_when_an_earlier_one_threw', () async {
      // Arrange
      final settings = SettingsCubitTestApi();
      await settings.givenAChangeThatThrew();

      // Act
      await settings.whenTheMusicIsToggled();

      // Assert
      settings.thenTheScreenShows(SettingsMother.withAudio(musicOn: false));
    });

    test('should_keep_the_music_on_when_turning_it_off_fails', () async {
      // Arrange
      final settings = SettingsCubitTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheMusicIsToggled();

      // Assert
      settings
        ..thenTheScreenShows(SettingsMother.untouched())
        ..thenAStorageFailureIsShown();
    });
  });

  group('RN-COM-117', () {
    test('should_show_the_symbols_hidden_when_the_player_hides_them', () async {
      // Arrange
      final settings = SettingsCubitTestApi();

      // Act
      await settings.whenTheTileSymbolsAreChosen(on: false);

      // Assert
      settings.thenTheScreenShows(SettingsMother.withHiddenTileSymbols());
    });

    test('should_keep_showing_the_symbols_when_saving_fails', () async {
      // Arrange
      final settings = SettingsCubitTestApi().givenTheStorageFails();

      // Act
      await settings.whenTheTileSymbolsAreChosen(on: false);

      // Assert
      settings
        ..thenTheScreenShows(SettingsMother.untouched())
        ..thenAStorageFailureIsShown();
    });
  });
}
