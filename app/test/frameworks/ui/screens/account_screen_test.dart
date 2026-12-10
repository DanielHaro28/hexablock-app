import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../../support/account_screen_driver.dart';

void main() {
  group('RF-70', () {
    testWidgets(
      'should_ask_for_name_email_and_password_when_the_player_opens_the_create_tab',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es');

        // Act
        await screen.whenThePlayerOpensTheCreateTab();

        // Assert
        screen
          ..thenTheFieldsAre({
            AccountScreenField.displayName: 'Nombre de jugador',
            AccountScreenField.email: 'Correo',
            AccountScreenField.password: 'Contraseña',
          })
          ..thenTheHintOf(
            AccountScreenField.password,
            'Mínimo 15 caracteres; puede ser una frase',
          )
          ..thenTheButtonSays('Crear cuenta')
          ..thenTheButtonIsEnabled(enabled: true)
          ..thenTheSelectedTabIs(signIn: false);
      },
    );

    testWidgets('should_close_when_the_account_is_created', (tester) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheApiCreatesTheAccount();

      // Act
      await screen.whenThePlayerSends();

      // Assert
      screen.thenTheScreenClosed();
    });

    testWidgets('should_show_the_password_when_the_player_taps_the_eye', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester);

      // Act
      await screen.whenThePlayerRevealsThePassword(AccountMother.password);

      // Assert
      screen.thenThePasswordIsVisible(visible: true);
    });
  });

  group('SEC-API-02', () {
    testWidgets(
      'should_say_too_short_next_to_the_password_when_it_has_14_characters',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiCreatesTheAccount();

        // Act
        await screen.whenThePlayerSends(password: AccountMother.passwordOf(14));

        // Assert
        screen
          ..thenTheErrorOf(
            AccountScreenField.password,
            'Es muy corta: usa 15 caracteres o más.',
          )
          ..thenTheScreenIsOpen();
      },
    );

    testWidgets('should_say_too_common_in_english_when_the_app_is_in_english', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheApiRefuses(const {'/password': 'too-common'});

      // Act
      await screen.whenThePlayerSends();

      // Assert
      screen.thenTheErrorOf(
        AccountScreenField.password,
        'That one is too common; try a phrase of your own.',
      );
    });
  });

  group('RN-COM-109', () {
    testWidgets('should_say_the_name_is_taken_next_to_the_name', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheApiAnswersTaken('display-name-taken');

      // Act
      await screen.whenThePlayerSends();

      // Assert
      screen.thenTheErrorOf(
        AccountScreenField.displayName,
        'Ese nombre ya lo usa otra persona.',
      );
    });

    testWidgets('should_say_the_email_is_taken_next_to_the_email', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheApiAnswersTaken('email-taken');

      // Act
      await screen.whenThePlayerSends();

      // Assert
      screen.thenTheErrorOf(
        AccountScreenField.email,
        'Ese correo ya tiene una cuenta.',
      );
    });

    testWidgets(
      'should_say_which_characters_the_name_accepts_when_the_api_refuses_its_format',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiRefuses(const {'/displayName': 'invalid-format'});

        // Act
        await screen.whenThePlayerSends();

        // Assert
        screen.thenTheErrorOf(
          AccountScreenField.displayName,
          'Usa letras, números, espacios, «_», «-» o «.», sin espacios al '
          'principio ni al final.',
        );
      },
    );
  });

  group('RF-75', () {
    testWidgets(
      'should_say_the_progress_stays_on_the_phone_and_disable_the_button_when_offline',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenThereIsNoConnection();

        // Act
        await screen.whenTheScreenOpens();

        // Assert
        screen
          ..thenTheNoticeSays(
            'Sin conexión. Tu progreso sigue guardado en este teléfono.',
          )
          ..thenTheButtonIsEnabled(enabled: false);
      },
    );

    testWidgets(
      'should_close_and_keep_the_guest_when_the_player_continues_without_an_account',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester);

        // Act
        await screen.whenThePlayerContinuesAsGuest();

        // Assert
        screen.thenTheScreenClosed();
        await screen.thenThePlayerIsStillTheGuest();
      },
    );
  });

  group('D-211', () {
    testWidgets(
      'should_say_the_general_network_failure_when_the_request_fails_with_a_network',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheRequestDoesNotGetThrough();

        // Act
        await screen.whenThePlayerSends();

        // Assert
        screen
          ..thenTheNoticeSays(
            'No hay conexión. Revisa tu internet y prueba de nuevo.',
          )
          ..thenTheButtonIsEnabled(enabled: true);
      },
    );
  });

  group('D-183', () {
    testWidgets('should_say_too_many_attempts_when_the_api_answers_429', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es')
        ..givenTheApiAsksToWait();

      // Act
      await screen.whenThePlayerSends();

      // Assert
      screen
        ..thenTheNoticeSays(
          'Demasiados intentos. Espera un momento y prueba de nuevo.',
        )
        ..thenNoFieldShowsAnError();
    });
  });

  group('SEC-MOB-01', () {
    testWidgets(
      'should_keep_the_keyboard_from_learning_the_password_when_it_is_shown',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester);

        // Act
        await screen.whenThePlayerRevealsThePassword(AccountMother.password);

        // Assert
        screen
          ..thenTheKeyboardLearns(AccountScreenField.password, learns: false)
          ..thenTheKeyboardLearns(AccountScreenField.email, learns: true);
      },
    );
  });

  group('RF-71', () {
    testWidgets('should_ask_for_email_and_password_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheFieldsAre({
          AccountScreenField.email: 'Correo',
          AccountScreenField.password: 'Contraseña',
        })
        ..thenThereIsNoHintUnder(AccountScreenField.password)
        ..thenTheButtonSays('Entrar')
        ..thenTheButtonIsEnabled(enabled: true)
        ..thenTheSelectedTabIs(signIn: true);
    });

    testWidgets('should_close_when_the_account_signs_in', (tester) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheApiSignsTheAccountIn();

      // Act
      await screen.whenThePlayerSignsIn();

      // Assert
      screen.thenTheScreenClosed();
    });
  });

  group('D-210', () {
    testWidgets(
      'should_say_the_email_or_the_password_do_not_match_when_the_api_refuses_them',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiRefusesTheCredentials();

        // Act
        await screen.whenThePlayerSignsIn();

        // Assert
        screen
          ..thenTheErrorOf(
            AccountScreenField.password,
            'El correo o la contraseña no coinciden.',
          )
          ..thenTheScreenIsOpen();
        await screen.thenThePlayerIsStillTheGuest();
      },
    );

    testWidgets('should_say_it_in_english_when_the_device_speaks_english', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('en')
        ..givenTheApiRefusesTheCredentials();

      // Act
      await screen.whenThePlayerSignsIn();

      // Assert
      screen.thenTheErrorOf(
        AccountScreenField.password,
        'The email or the password does not match.',
      );
    });
  });

  group('D-237', () {
    testWidgets(
      'should_say_to_sign_out_first_when_another_account_is_signed_in',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiSignsTheAccountIn()
          ..givenAnotherAccountIsSignedIn();

        // Act
        await screen.whenThePlayerSignsIn();

        // Assert
        screen
          ..thenTheNoticeSays(
            'Ya hay una cuenta con la sesión iniciada. Cierra sesión primero.',
          )
          ..thenTheScreenIsOpen();
      },
    );

    testWidgets('should_stay_open_when_the_player_leaves_while_signing_in', (
      tester,
    ) async {
      // Arrange: leaving would lose the answer, and opening the screen
      // again would send a second sign-in
      final screen = AccountScreenDriver(tester)..givenTheApiTakesItsTime();

      // Act
      await screen.whenThePlayerTriesToLeaveWhileSigningIn();

      // Assert
      screen
        ..thenTheScreenIsOpen()
        ..thenTheSystemBackLeaves(leaves: false);
    });
  });

  group('D-241', () {
    testWidgets(
      'should_say_to_check_the_data_when_the_password_to_sign_in_is_empty',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiSignsTheAccountIn();

        // Act
        await screen.whenThePlayerSignsIn(password: '');

        // Assert
        screen
          ..thenTheErrorOf(
            AccountScreenField.password,
            'Revisa los datos y prueba de nuevo.',
          )
          ..thenTheScreenIsOpen();
      },
    );
  });

  group('RF-71', () {
    testWidgets('should_hide_the_password_again_when_the_tab_changes', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester);

      // Act
      await screen.whenThePlayerShowsThePasswordAndChangesTab();

      // Assert
      screen.thenThePasswordIsVisible(visible: false);
    });
  });

  group('RF-73', () {
    testWidgets(
      'should_show_the_guest_progress_sheet_in_spanish_when_signing_in_with_guest_progress',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSignsIn();

        // Assert
        screen
          ..thenTheGuestImportSheetShows(
            title: 'Tienes progreso como invitado',
            body: '¿Lo pasamos a tu cuenta?',
            accept: 'Sí, pasarlo',
            skip: 'Ahora no',
          )
          ..thenTheScreenIsOpen()
          ..thenTheSystemBackLeaves(leaves: false);
      },
    );

    testWidgets(
      'should_show_the_guest_progress_sheet_in_english_when_the_device_speaks_english',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('en')
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSignsIn();

        // Assert
        screen.thenTheGuestImportSheetShows(
          title: 'You have progress as a guest',
          body: 'Shall we move it to your account?',
          accept: 'Yes, move it',
          skip: 'Not now',
        );
      },
    );

    testWidgets(
      'should_show_the_guest_progress_sheet_when_creating_an_account_with_guest_progress',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiCreatesTheAccount()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSends();

        // Assert
        screen
          ..thenTheGuestImportSheetShows(
            title: 'Tienes progreso como invitado',
            body: '¿Lo pasamos a tu cuenta?',
            accept: 'Sí, pasarlo',
            skip: 'Ahora no',
          )
          ..thenTheScreenIsOpen();
      },
    );
  });

  group('RN-COM-88', () {
    testWidgets(
      'should_import_guest_progress_and_close_when_the_player_taps_accept',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSignsInAndAcceptsGuestImport();

        // Assert
        await screen.thenTheAccountHasTheGuestProgress();
        await screen.thenTheGuestHasNoProgress();
        screen.thenTheScreenClosed();
      },
    );

    testWidgets(
      'should_keep_guest_progress_and_close_when_the_player_taps_not_now',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSignsInAndDeclinesGuestImport();

        // Assert
        await screen.thenTheGuestStillHasItsProgress();
        screen.thenTheScreenClosed();
      },
    );

    testWidgets(
      'should_keep_guest_progress_and_close_when_the_player_taps_outside_the_sheet',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerSignsInAndTapsOutsideTheGuestImportSheet();

        // Assert
        await screen.thenTheGuestStillHasItsProgress();
        screen.thenTheScreenClosed();
      },
    );

    testWidgets(
      'should_block_leaving_and_buttons_while_importing_guest_progress',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingTakesItsTime();

        // Act
        await screen.whenThePlayerStartsImportingGuestProgress();

        // Assert
        screen
          ..thenTheGuestImportButtonsAreEnabled(enabled: false)
          ..thenTheSystemBackLeaves(leaves: false)
          ..thenTheScreenIsOpen();
      },
    );

    testWidgets(
      'should_show_a_notice_and_stay_open_when_importing_guest_progress_fails',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheDeviceLanguageIs('es')
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingGuestProgressFails();

        // Act
        await screen.whenThePlayerSignsInAndAcceptsGuestImport();

        // Assert
        screen
          ..thenTheGuestImportSheetShowsNotice(
            'No pudimos guardar en tu dispositivo. Prueba de nuevo.',
          )
          ..thenTheGuestImportButtonsAreEnabled(enabled: true)
          ..thenTheScreenIsOpen();
        await screen.thenTheGuestStillHasItsProgress();
      },
    );

    testWidgets(
      'should_keep_guest_progress_and_close_when_the_player_presses_back_during_asking',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress();

        // Act
        await screen.whenThePlayerPressesBackDuringGuestImport();

        // Assert
        await screen.thenTheGuestStillHasItsProgress();
        screen.thenTheScreenClosed();
      },
    );

    testWidgets(
      'should_keep_sheet_open_when_tapping_outside_while_importing',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingTakesItsTime();

        // Act
        await screen.whenThePlayerTapsOutsideWhileImportingGuestProgress();

        // Assert
        screen
          ..thenTheGuestImportButtonsAreEnabled(enabled: false)
          ..thenTheScreenIsOpen();
      },
    );

    testWidgets(
      'should_import_and_close_when_the_player_retries_after_a_failure',
      (tester) async {
        // Arrange
        final screen = AccountScreenDriver(tester)
          ..givenTheApiSignsTheAccountIn()
          ..givenTheGuestHasProgress()
          ..givenImportingGuestProgressFails();

        // Act
        await screen.whenThePlayerRetriesGuestImportAfterFailure();

        // Assert
        await screen.thenTheAccountHasTheGuestProgress();
        await screen.thenTheGuestHasNoProgress();
        screen.thenTheScreenClosed();
      },
    );
  });
}
