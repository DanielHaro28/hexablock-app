import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../../support/account_screen_driver.dart';

void main() {
  group('RF-70', () {
    testWidgets('should_ask_for_name_email_and_password_when_it_opens', (
      tester,
    ) async {
      // Arrange
      final screen = AccountScreenDriver(tester)
        ..givenTheDeviceLanguageIs('es');

      // Act
      await screen.whenTheScreenOpens();

      // Assert
      screen
        ..thenTheFieldsAre(['Nombre de jugador', 'Correo', 'Contraseña'])
        ..thenTheHintOf(
          AccountScreenField.password,
          'Mínimo 15 caracteres; puede ser una frase',
        )
        ..thenTheButtonIsEnabled(enabled: true)
        ..thenOnlyTheCreateTabIsActive();
    });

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
}
