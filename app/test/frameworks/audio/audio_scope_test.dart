import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/frameworks/audio/app_sounds.dart';

import '../../support/audio_scope_driver.dart';

void main() {
  group('D-199 · the audio of the app', () {
    testWidgets('should_play_the_music_and_click_when_a_button_is_tapped', (
      tester,
    ) async {
      // Arrange
      final driver = AudioScopeDriver(tester);
      await driver.whenTheAppStarts();

      // Act
      await driver.whenThePlayerTapsAButton();

      // Assert
      driver
        ..thenTheMusicDid(['start'])
        ..thenTheEffectsHeardAre([AppSounds.click]);
    });

    testWidgets('should_pause_the_music_when_the_player_silences_it', (
      tester,
    ) async {
      // Arrange
      final driver = AudioScopeDriver(tester);
      await driver.whenTheAppStarts();

      // Act
      await driver.whenThePlayerTogglesTheMusic();

      // Assert
      driver.thenTheMusicDid(['start', 'pause']);
    });

    testWidgets('should_pause_and_resume_when_the_app_leaves_and_comes_back', (
      tester,
    ) async {
      // Arrange
      final driver = AudioScopeDriver(tester);
      await driver.whenTheAppStarts();

      // Act
      await driver.whenTheAppBecomes(AppLifecycleState.inactive);
      await driver.whenTheAppBecomes(AppLifecycleState.hidden);
      await driver.whenTheAppBecomes(AppLifecycleState.paused);
      await driver.whenTheAppBecomes(AppLifecycleState.hidden);
      await driver.whenTheAppBecomes(AppLifecycleState.inactive);
      await driver.whenTheAppBecomes(AppLifecycleState.resumed);

      // Assert
      driver.thenTheMusicDid(['start', 'pause', 'resume']);
    });
  });

  group('WEB-01 · audio unlock on interaction', () {
    testWidgets(
      'should_start_music_on_first_pointer_down_when_initial_start_failed',
      (tester) async {
        // Arrange
        final driver = AudioScopeDriver(tester).givenStartMusicFailsOnce();
        await driver.whenTheAppStarts();

        // Act
        await driver.whenThePlayerClicksWithMouse();

        // Assert
        driver.thenTheMusicDid(['start']);
      },
    );
  });
}
