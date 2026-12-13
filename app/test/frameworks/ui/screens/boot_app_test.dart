import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../../support/boot_app_driver.dart';

const _quick = Duration(milliseconds: 100);
const _minimum = Duration(milliseconds: 800);

void main() {
  group('PRG-05', () {
    testWidgets('should_show_the_loading_screen_when_the_app_starts', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceLanguageIs('es')
          .givenAReadThatDoesNotEnd();

      // Act
      await app.whenTheAppStarts();

      // Assert
      app.thenTheLoadingScreenIsShown();
      app.thenTheStatusSays('Abriendo tu panal… 0 %');
      await app.letTheReadTimeOut();
    });

    testWidgets('should_stay_loading_when_the_read_is_quicker_than_800_ms', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceLanguageIs('es')
          .givenAReadThatEndsAfter(_quick);
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 700));

      // Assert
      app.thenTheLoadingScreenIsShown();
      app.thenTheStatusSays('Abriendo tu panal… 50 %');
      await app.whenTimePasses(_minimum);
    });

    testWidgets('should_open_the_first_screen_when_the_read_ends_well', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatEndsAfter(_quick);
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheFirstScreenIsShown();
      app.thenTheAppIsReady(times: 1);
    });

    testWidgets('should_say_it_could_not_read_when_the_read_fails', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceLanguageIs('es')
          .givenAReadThatFails();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheReadErrorIsShown([
        'No pudimos leer tu progreso',
        'No tocamos tu progreso',
        'Reintentar',
        'Jugar sin guardar',
        'No se guardará nada hasta que vuelvas a abrir la app.',
      ]);
      app.thenNothingOverflows();
    });

    testWidgets('should_speak_the_chosen_language_when_the_read_fails_later', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceLanguageIs('es')
          .givenAReadThatFails(language: AppLanguage.en);
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheReadErrorIsShown([
        'We couldn’t read your progress',
        'We didn’t touch your progress',
        'Try again',
        'Play without saving',
      ]);
    });

    testWidgets('should_read_again_when_the_player_taps_retry', (tester) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenAReadThatFails()
          .givenAReadThatEndsAfter(_quick);
      await app.whenTheAppStarts();
      await app.whenTimePasses(_minimum);

      // Act
      await app.whenThePlayerTapsRetry();
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheDeviceWasRead(times: 2);
      app.thenTheFirstScreenIsShown();
    });

    testWidgets('should_show_the_error_when_the_read_takes_over_4_seconds', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(seconds: 4));

      // Assert
      app.thenTheReadErrorIsShown();
    });

    testWidgets(
      'should_drop_the_late_data_when_the_read_ends_after_4_seconds',
      (tester) async {
        // Arrange
        final app = BootAppDriver(tester).givenAReadThatDoesNotEnd();
        await app.whenTheAppStarts();
        await app.whenTimePasses(const Duration(seconds: 4));

        // Act
        await app.whenTheSlowReadEnds();

        // Assert
        app.thenTheReadErrorIsShown();
        app.thenTheLateDataIsDiscarded();
      },
    );
  });

  group('RN-COM-114', () {
    testWidgets('should_open_without_saving_when_the_player_chooses_it', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatFails();
      await app.whenTheAppStarts();
      await app.whenTimePasses(_minimum);
      await app.whenThePlayerTapsPlayWithoutSaving();

      // Act
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheFirstScreenIsShown();
      app.thenTheAppOpenedWith('memory');
      app.thenTheDeviceWasRead(times: 1);
    });

    testWidgets(
      'should_show_the_error_again_when_opening_without_saving_fails',
      (tester) async {
        // Arrange
        final app = BootAppDriver(tester)
            .givenAReadThatFails()
            .givenOpeningWithoutSavingFails();
        await app.whenTheAppStarts();
        await app.whenTimePasses(_minimum);
        await app.whenThePlayerTapsPlayWithoutSaving();

        // Act
        await app.whenTimePasses(_minimum);

        // Assert
        app.thenTheReadErrorIsShown();
      },
    );
  });

  group('RN-COM-114 slow read', () {
    testWidgets('should_stop_the_slow_read_when_it_was_abandoned', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenAReadWithAnotherStepThatDoesNotEnd();
      await app.whenTheAppStarts();
      await app.whenTimePasses(const Duration(seconds: 4));

      // Act
      await app.whenTheSlowReadEnds();

      // Assert
      app.thenTheSlowReadStopped();
      app.thenTheReadErrorIsShown();
    });
  });

  group('PRG-05 Abi', () {
    testWidgets('should_sip_her_tea_while_the_read_goes_on', (tester) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 1200));

      // Assert
      app.thenAbiIsSipping();
      await app.letTheReadTimeOut();
    });

    testWidgets('should_stay_still_without_steam_when_the_read_fails', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatFails();
      await app.whenTheAppStarts();
      await app.whenTimePasses(_minimum);

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 300));

      // Assert
      app.thenAbiIsStillWithoutSteam();
    });

    testWidgets('should_stay_still_with_steam_when_motion_is_reduced', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceReducesMotion()
          .givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 1200));

      // Assert
      app.thenAbiIsStillWithSteam();
      await app.letTheReadTimeOut();
    });

    testWidgets('should_not_slide_the_name_when_motion_is_reduced', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceReducesMotion()
          .givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 500));

      // Assert
      app.thenTheNameDidNotMove();
      await app.letTheReadTimeOut();
    });

    testWidgets('should_slide_the_name_in_when_the_app_starts', (tester) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 500));

      // Assert
      app.thenTheNameSlidUp();
      await app.letTheReadTimeOut();
    });

    testWidgets('should_fade_the_loading_screen_out_when_the_read_ends_well', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatEndsAfter(_quick);
      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(_minimum);

      // Assert
      app.thenTheLoadingScreenIsFadingOut();
      // It does not come in again while it leaves.
      app.thenTheNameSlidUp();
    });

    testWidgets('should_remove_the_loading_screen_when_the_fade_ends', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester).givenAReadThatEndsAfter(_quick);
      await app.whenTheAppStarts();
      await app.whenTimePasses(_minimum);

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 250));

      // Assert
      app.thenTheLoadingScreenIsGone();
    });

    testWidgets('should_not_bring_the_name_in_again_when_the_player_retries', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenAReadThatFails()
          .givenAReadThatDoesNotEnd();
      await app.whenTheAppStarts();
      await app.whenTimePasses(_minimum);
      await app.whenTimePasses(const Duration(milliseconds: 500));

      // Act
      await app.whenThePlayerTapsRetry();

      // Assert
      app.thenTheNameSlidUp();
      await app.letTheReadTimeOut();
    });

    testWidgets('should_describe_abi_when_the_device_is_in_english', (
      tester,
    ) async {
      // Arrange
      final app = BootAppDriver(tester)
          .givenTheDeviceLanguageIs('en')
          .givenAReadThatDoesNotEnd();

      await app.whenTheAppStarts();

      // Act
      await app.whenTimePasses(const Duration(milliseconds: 500));

      // Assert
      app.thenAbiIsCalled('Abi sipping her tea');
      await app.letTheReadTimeOut();
    });
  });
}
