import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';

import '../../support/audio_facade_test_api.dart';

void main() {
  group('RN-COM-111 · music and effects apart', () {
    test('should_play_an_effect_when_the_effects_are_on', () async {
      // Arrange
      final api = AudioFacadeTestApi();
      await api.whenThePlayerChooses(music: false);

      // Act
      await api.whenPlaying(AppSounds.place);

      // Assert
      api
        ..thenTheEffectsHeardAre([AppSounds.place])
        ..thenTheMusicDid([]);
    });

    test('should_stay_silent_when_the_effects_are_off', () async {
      // Arrange
      final api = AudioFacadeTestApi();
      await api.whenThePlayerChooses(effects: false);

      // Act
      await api.whenPlaying(AppSounds.place);

      // Assert
      api
        ..thenTheEffectsHeardAre([])
        ..thenTheMusicDid(['start']);
    });

    test('should_stay_silent_when_the_settings_are_not_known_yet', () async {
      // Arrange
      final api = AudioFacadeTestApi();

      // Act
      await api.whenPlaying(AppSounds.click);

      // Assert
      api.thenTheEffectsHeardAre([]);
    });

    test(
      'should_pause_and_resume_when_the_music_is_turned_off_and_on',
      () async {
        // Arrange
        final api = AudioFacadeTestApi();
        await api.whenThePlayerChooses();

        // Act
        await api.whenThePlayerChooses(music: false);
        await api.whenThePlayerChooses();

        // Assert
        api.thenTheMusicDid(['start', 'pause', 'resume']);
      },
    );

    test('should_end_paused_when_two_taps_come_without_waiting', () async {
      // Arrange
      final api = AudioFacadeTestApi();

      // Act
      final on = api.whenThePlayerChooses();
      final off = api.whenThePlayerChooses(music: false);
      await Future.wait([on, off]);

      // Assert
      api.thenTheMusicDid(['start', 'pause']);
    });
  });

  group('D-199 · background', () {
    test('should_pause_the_music_when_the_app_is_hidden', () async {
      // Arrange
      final api = AudioFacadeTestApi();
      await api.whenThePlayerChooses();

      // Act
      await api.whenTheAppIsHidden();
      await api.whenPlaying(AppSounds.pop);
      await api.whenTheAppComesBack();

      // Assert
      api
        ..thenTheMusicDid(['start', 'pause', 'resume'])
        ..thenTheEffectsHeardAre([]);
    });

    test(
      'should_not_start_the_music_when_it_is_off_and_the_app_comes_back',
      () async {
        // Arrange
        final api = AudioFacadeTestApi();
        await api.whenThePlayerChooses(music: false);

        // Act
        await api.whenTheAppIsHidden();
        await api.whenTheAppComesBack();

        // Assert
        api.thenTheMusicDid([]);
      },
    );
  });

  group('RNF-35 · a failure of the audio does not reach the game', () {
    test(
      'should_log_and_load_the_rest_when_a_sound_cannot_be_loaded',
      () async {
        // Arrange
        final api = AudioFacadeTestApi().givenABrokenSound(AppSounds.place);

        // Act
        await api.whenPreloading([AppSounds.place, AppSounds.pop]);

        // Assert
        api
          ..thenIsLoaded(AppSounds.pop)
          ..thenTheFailureIsLogged();
      },
    );
  });

  group('WEB-01 · audio unlock after user interaction', () {
    test(
      'should_retry_starting_music_when_unlock_is_called_after_autoplay_block',
      () async {
        // Arrange
        final api = AudioFacadeTestApi().givenStartMusicFailsOnce();
        await api.whenThePlayerChooses();

        // Act
        await api.whenUnlockingAudio();

        // Assert
        api.thenTheMusicDid(['start']);
      },
    );

    test('should_not_start_music_on_unlock_when_music_is_off', () async {
      // Arrange
      final api = AudioFacadeTestApi();
      await api.whenThePlayerChooses(music: false);

      // Act
      await api.whenUnlockingAudio();

      // Assert
      api.thenTheMusicDid([]);
    });

    test(
      'should_not_start_music_on_unlock_when_app_is_in_background',
      () async {
        // Arrange
        final api = AudioFacadeTestApi().givenStartMusicFailsOnce();
        await api.whenThePlayerChooses();
        await api.whenTheAppIsHidden();

        // Act
        await api.whenUnlockingAudio();

        // Assert
        api.thenTheMusicDid([]);
      },
    );

    test(
      'should_not_start_music_on_unlock_when_app_is_in_background',
      () async {
        // Arrange
        final api = AudioFacadeTestApi().givenStartMusicFailsOnce();
        await api.whenThePlayerChooses();
        await api.whenTheAppIsHidden();

        // Act
        await api.whenUnlockingAudio();

        // Assert
        api.thenTheMusicDid([]);
      },
    );
  });
}
