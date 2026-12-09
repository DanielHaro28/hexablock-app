import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/adapters/presentation/account/register_state.dart';

import '../../support/register_cubit_test_api.dart';

void main() {
  group('RF-70', () {
    test('should_activate_the_account_when_the_data_is_valid', () async {
      // Arrange
      final account = RegisterCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends();

      // Assert
      await account.thenTheAccountIsActive();
      account
        ..thenTheFieldsSay(const {})
        ..thenTheFailureIs(null);
    });

    test('should_clear_the_last_errors_when_the_player_sends_again', () async {
      // Arrange
      final account = RegisterCubitTestApi();

      // Act
      await account.whenThePlayerSendsAgainAfterARefusal();

      // Assert
      account.thenTheFieldsSay(const {});
      await account.thenTheAccountIsActive();
    });
  });

  group('SEC-MOB-01', () {
    test('should_keep_the_session_when_the_account_is_created', () async {
      // Arrange
      final account = RegisterCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account.thenTheSessionIsKept();
    });
  });

  group('SEC-API-02', () {
    test('should_say_too_short_without_sending_when_the_password_has_14_characters', () async {
      // Arrange
      final account = RegisterCubitTestApi()..givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerSends(password: AccountMother.passwordOf(14));

      // Assert
      account
        ..thenTheFieldsSay(const {AccountField.password: 'too-short'})
        ..thenNothingWasSent();
      await account.thenThePlayerIsStillTheGuest();
    });

    test(
      'should_say_too_common_next_to_the_password_when_the_api_refuses_it',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()
          ..givenTheApiRefuses(const {'/password': 'too-common'});

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {AccountField.password: 'too-common'})
          ..thenTheFailureIs(null);
        await account.thenThePlayerIsStillTheGuest();
      },
    );
  });

  group('RN-COM-109', () {
    test(
      'should_say_the_name_is_taken_next_to_the_name_when_the_api_answers_409',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()
          ..givenTheApiAnswersTaken('display-name-taken');

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {
            AccountField.displayName: 'display-name-taken',
          })
          ..thenTheFailureIs(null);
      },
    );

    test('should_say_the_email_is_taken_next_to_the_email_when_the_api_answers_409', () async {
      // Arrange
      final account = RegisterCubitTestApi()
        ..givenTheApiAnswersTaken('email-taken');

      // Act
      await account.whenThePlayerSends();

      // Assert
      account
        ..thenTheFieldsSay(const {AccountField.email: 'email-taken'})
        ..thenTheFailureIs(null);
    });

    test(
      'should_show_each_invalid_field_next_to_it_when_the_api_answers_400',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()
          ..givenTheApiRefuses(const {
            '/displayName': 'invalid-format',
            '/email': 'invalid-format',
          });

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {
            AccountField.displayName: 'invalid-format',
            AccountField.email: 'invalid-format',
          })
          ..thenTheFailureIs(null);
      },
    );

    test(
      'should_show_a_general_failure_when_the_api_refuses_no_known_field',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()
          ..givenTheApiRefuses(const {'': 'invalid-request'});

        // Act
        await account.whenThePlayerSends();

        // Assert
        account
          ..thenTheFieldsSay(const {})
          ..thenTheFailureIs(const ValidationFailure({'': 'invalid-request'}));
      },
    );
  });

  group('RF-75', () {
    test(
      'should_not_let_the_player_send_when_there_is_no_connection',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()..givenThereIsNoConnection();

        // Act
        await account.whenTheScreenOpens();

        // Assert
        account.thenThePlayerCanSend(can: false);
        await account.thenThePlayerIsStillTheGuest();
      },
    );

    test(
      'should_ignore_the_form_when_the_player_sends_it_without_connection',
      () async {
        // Arrange
        final account = RegisterCubitTestApi()
          ..givenThereIsNoConnection()
          ..givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerSends();

        // Assert
        account.thenNothingWasSent();
        await account.thenThePlayerIsStillTheGuest();
      },
    );

    test('should_let_the_player_send_when_the_connection_comes_back', () async {
      // Arrange
      final account = RegisterCubitTestApi()..givenThereIsNoConnection();

      // Act
      await account.whenTheConnectionComesBack();

      // Assert
      account.thenThePlayerCanSend(can: true);
    });

    test('should_say_there_is_no_connection_and_keep_the_guest_when_the_request_fails', () async {
      // Arrange
      final account = RegisterCubitTestApi()
        ..givenTheRequestDoesNotGetThrough();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account
        ..thenTheFailureIs(const NetworkFailure())
        ..thenThePlayerCanSend(can: true);
      await account.thenThePlayerIsStillTheGuest();
    });
  });

  group('D-183', () {
    test('should_say_too_many_attempts_when_the_api_answers_429', () async {
      // Arrange
      final account = RegisterCubitTestApi()..givenTheApiAsksToWait();

      // Act
      await account.whenThePlayerSends();

      // Assert
      account.thenTheFailureIs(
        const NetworkFailure(retryAfter: Duration(seconds: 30)),
      );
    });
  });
}
