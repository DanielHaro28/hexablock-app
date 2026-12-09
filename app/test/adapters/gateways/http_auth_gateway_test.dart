import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../../support/auth_gateway_test_api.dart';
import '../../support/auth_response_mother.dart';
import '../../support/problem_json_mother.dart';

/// `HttpAuthGateway` against the contract (`openapi.yaml`, API-01): what
/// it sends, what it reads of the answer and what it throws.
void main() {
  group('RF-70', () {
    test(
      'should_post_to_the_register_endpoint_when_the_player_registers',
      () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiCreatesTheAccount();

        // Act
        await api.whenThePlayerRegisters();

        // Assert
        api.thenTheRequestWentTo('/v1/auth/register');
      },
    );

    test(
      'should_send_what_the_player_wrote_when_the_player_registers',
      () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiCreatesTheAccount();

        // Act
        await api.whenThePlayerRegisters();

        // Assert
        api.thenTheRequestCarried({
          'email': AccountMother.email,
          'password': AccountMother.password,
          'displayName': AccountMother.displayName,
        });
      },
    );

    test('should_sign_in_as_the_subject_of_the_token_when_the_api_creates_the_account', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiCreatesTheAccount();

      // Act
      await api.whenThePlayerRegisters();

      // Assert: the session ends 24 h after it started (D-44, D-174)
      api.thenThePlayerIsSignedInAs(
        SignedIn(
          account: const ProfileId(AccountMother.id),
          displayName: AccountMother.displayName,
          session: SessionMother.of(accessToken: AuthResponseMother.token),
        ),
      );
    });
  });

  group('RF-71', () {
    test(
      'should_post_to_the_login_endpoint_when_the_player_signs_in',
      () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiSignsTheAccountIn();

        // Act
        await api.whenThePlayerSignsIn();

        // Assert
        api.thenTheRequestWentTo('/v1/auth/login');
      },
    );

    test(
      'should_send_the_email_and_the_password_when_the_player_signs_in',
      () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiSignsTheAccountIn();

        // Act
        await api.whenThePlayerSignsIn();

        // Assert
        api.thenTheRequestCarried({
          'email': AccountMother.email,
          'password': AccountMother.password,
        });
      },
    );

    test('should_sign_in_as_the_subject_of_the_token_when_the_api_accepts_the_credentials', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await api.whenThePlayerSignsIn();

      // Assert: the session ends 24 h after it started (D-44, D-174)
      api.thenThePlayerIsSignedInAs(
        SignedIn(
          account: const ProfileId(AccountMother.id),
          displayName: AccountMother.displayName,
          session: SessionMother.of(accessToken: AuthResponseMother.token),
        ),
      );
    });

    test('should_not_trust_the_answer_when_the_login_answer_is_not_an_auth_response', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiSignsTheAccountIn(
        AuthResponseMother.of(expiresIn: 0),
      );

      // Act
      await api.whenThePlayerSignsIn();

      // Assert
      api.thenTheAnswerIsNotUnderstood();
    });
  });

  group('SEC-MOB-01', () {
    test(
      'should_send_no_token_when_an_expired_account_signs_in_again',
      () async {
        // Arrange: the session of the account is still on the device (D-237)
        final api = AuthGatewayTestApi()
            .givenTheDeviceKeeps(SessionMother.of())
            .givenTheApiSignsTheAccountIn();

        // Act
        await api.whenThePlayerSignsIn();

        // Assert
        api.thenTheRequestCarriedNoToken();
      },
    );

    test(
      'should_send_no_token_when_a_player_with_a_session_registers',
      () async {
        // Arrange
        final api = AuthGatewayTestApi()
            .givenTheDeviceKeeps(SessionMother.of())
            .givenTheApiCreatesTheAccount();

        // Act
        await api.whenThePlayerRegisters();

        // Assert
        api.thenTheRequestCarriedNoToken();
      },
    );
  });

  group('D-210', () {
    test('should_fail_with_an_error_of_the_whole_form_when_the_credentials_are_wrong', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiRefuses(
        401,
        ProblemJsonMother.invalidCredentials(),
      );

      // Act
      await api.whenThePlayerSignsIn();

      // Assert
      api.thenTheFieldsThatFailedAre({'': 'invalid-credentials'});
    });
  });

  group('D-184', () {
    test('should_say_it_may_have_reached_the_api_when_the_login_answer_never_comes', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheAnswerNeverComes();

      // Act
      await api.whenThePlayerSignsIn();

      // Assert
      api.thenItMayHaveReachedTheApi();
    });

    test('should_say_it_may_have_reached_the_api_when_the_register_answer_never_comes', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheAnswerNeverComes();

      // Act
      await api.whenThePlayerRegisters();

      // Assert
      api.thenItMayHaveReachedTheApi();
    });
  });

  group('D-183', () {
    test('should_ask_to_wait_when_there_were_too_many_attempts', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiRefuses(
        429,
        ProblemJsonMother.tooManyRequests(),
        headers: {
          'retry-after': ['30'],
        },
      );

      // Act
      await api.whenThePlayerSignsIn();

      // Assert
      api.thenItAsksToWait(const Duration(seconds: 30));
    });
  });

  group('RN-COM-109', () {
    test('should_throw_a_conflict_when_the_display_name_is_taken', () async {
      // Arrange
      final api = AuthGatewayTestApi().givenTheApiRefuses(
        409,
        ProblemJsonMother.displayNameTaken(),
      );

      // Act
      await api.whenThePlayerRegisters();

      // Assert
      api.thenItIsAConflict('display-name-taken');
    });
  });

  group('D-52', () {
    test(
      'should_say_the_password_is_too_common_when_the_api_says_so',
      () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiRefuses(
          400,
          ProblemJsonMother.passwordTooCommon(),
        );

        // Act
        await api.whenThePlayerRegisters();

        // Assert
        api.thenTheFieldsThatFailedAre({'/password': 'too-common'});
      },
    );
  });

  group('D-174', () {
    for (final (name, body) in [
      (
        'the_token_has_no_subject',
        AuthResponseMother.of(
          accessToken: AuthResponseMother.tokenWith({'role': 'player'}),
        ),
      ),
      (
        'the_token_is_not_a_jwt',
        AuthResponseMother.of(accessToken: 'not-a-json-web-token-at-all'),
      ),
      ('expires_in_is_not_a_number', AuthResponseMother.of(expiresIn: '1d')),
      ('expires_in_is_not_positive', AuthResponseMother.of(expiresIn: 0)),
      (
        'expires_in_is_longer_than_the_contract_gives',
        AuthResponseMother.of(expiresIn: 86401),
      ),
      (
        'expires_in_would_overflow_the_date',
        AuthResponseMother.of(expiresIn: 9007199254740991),
      ),
      (
        'the_subject_is_the_guest',
        AuthResponseMother.of(
          accessToken: AuthResponseMother.tokenWith({'sub': 'guest'}),
        ),
      ),
      ('the_display_name_is_empty', AuthResponseMother.of(displayName: '')),
      (
        'the_display_name_breaks_the_pattern',
        AuthResponseMother.of(displayName: ' Ana'),
      ),
      ('the_token_type_is_not_bearer', AuthResponseMother.of(tokenType: 'Mac')),
      (
        'it_has_a_key_the_contract_does_not_name',
        AuthResponseMother.of(extra: {'refreshToken': 'test-refresh-token'}),
      ),
    ]) {
      test('should_not_trust_the_answer_when_$name', () async {
        // Arrange
        final api = AuthGatewayTestApi().givenTheApiCreatesTheAccount(body);

        // Act
        await api.whenThePlayerRegisters();

        // Assert
        api.thenTheAnswerIsNotUnderstood();
      });
    }
  });
}
