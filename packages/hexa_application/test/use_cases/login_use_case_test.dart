import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RF-71', () {
    test('should_sign_the_player_in_with_the_account_when_the_credentials_are_right', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenThePlayerIsSignedInAs(ProfileMother.account());
    });

    test(
      'should_make_the_account_the_active_profile_when_the_player_signs_in',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.account());
      },
    );

    test(
      'should_send_what_the_player_wrote_when_the_player_signs_in',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenTheApiWasAskedToSignInWith(AccountMother.credentials());
      },
    );

    test(
      'should_keep_the_date_of_the_profile_when_the_account_was_on_the_device',
      () async {
        // Arrange
        final before = DateTime.utc(2026, 11, 2);
        final account = AccountTestApi()
            .givenTheDeviceHas(ProfileMother.account(at: before))
            .givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenThePlayerIsSignedInAs(ProfileMother.account(at: before));
      },
    );

    test(
      'should_take_the_name_the_api_gives_when_the_account_was_on_the_device',
      () async {
        // Arrange
        final account = AccountTestApi()
            .givenTheDeviceHas(ProfileMother.account(displayName: 'Ana'))
            .givenTheApiSignsTheAccountIn(displayName: 'Ana Sofía');

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheActiveProfileIs(
          ProfileMother.account(displayName: 'Ana Sofía'),
        );
      },
    );
  });

  group('SEC-MOB-01', () {
    test('should_keep_the_session_when_the_player_signs_in', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenTheSessionKeptIs(SessionMother.of());
    });
  });

  group('D-210', () {
    const wrong = ValidationException({'': 'invalid-credentials'});

    test(
      'should_let_the_error_of_the_form_through_when_the_credentials_are_wrong',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiRefuses(wrong);

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenTheRefusalComesThrough(wrong);
      },
    );

    test(
      'should_keep_the_guest_signed_in_when_the_credentials_are_wrong',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiRefuses(wrong);

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.guest());
      },
    );

    test('should_keep_no_session_when_the_credentials_are_wrong', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiRefuses(wrong);

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenNoSessionIsKept();
    });
  });

  group('D-236', () {
    test('should_keep_no_session_when_the_profile_cannot_be_activated_after_a_session_was_left', () async {
      // Arrange: a session was left and the database fails, so
      // no profile is ever active with the session of another account
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiSignsTheAccountIn()
          .givenTheProfileCannotBeActivated();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenNoSessionIsKept();
    });

    test('should_keep_the_session_left_when_the_api_refuses', () async {
      // Arrange: the gateway goes first, so a refusal changes nothing
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiRefuses(
            const ValidationException({'': 'invalid-credentials'}),
          );

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenTheSessionKeptIs(
        SessionMother.of(accessToken: AccountTestApi.previousToken),
      );
    });

    test('should_keep_the_new_session_when_the_player_signs_in_over_a_session_left', () async {
      // Arrange
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenTheSessionKeptIs(SessionMother.of());
    });
  });

  group('D-237', () {
    test(
      'should_refuse_when_the_player_signs_in_with_another_account_signed_in',
      () async {
        // Arrange: that account signs out first, so no sync of its own
        // results is ever sent with the token of the new one
        final account = AccountTestApi()
            .givenAnotherAccountIsSignedIn()
            .givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenItFailsWith(const RuleFailure(SignInRule.signedIn));
      },
    );

    test('should_send_nothing_when_the_player_signs_in_with_another_account_signed_in', () async {
      // Arrange
      final account = AccountTestApi()
          .givenAnotherAccountIsSignedIn()
          .givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenNothingReachedTheApi();
    });

    test('should_keep_the_session_signed_in_when_the_player_signs_in_with_another_account_signed_in', () async {
      // Arrange
      final account = AccountTestApi()
          .givenAnotherAccountIsSignedIn()
          .givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn();

      // Assert
      account.thenTheSessionKeptIs(
        SessionMother.of(accessToken: AccountTestApi.previousToken),
      );
    });

    test(
      'should_let_the_player_sign_in_when_the_session_of_the_account_expired',
      () async {
        // Arrange: the app asks to sign in again (RN-COM-87)
        final account = AccountTestApi()
            .givenTheSessionOfTheAccountExpired()
            .givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenTheSessionKeptIs(SessionMother.of());
      },
    );

    test(
      'should_let_the_player_sign_in_when_the_account_has_no_session',
      () async {
        // Arrange: keeping the session failed before (D-174)
        final account = AccountTestApi()
            .givenTheAccountHasNoSession()
            .givenTheApiSignsTheAccountIn();

        // Act
        await account.whenThePlayerSignsIn();

        // Assert
        account.thenTheSessionKeptIs(SessionMother.of());
      },
    );
  });

  group('D-241', () {
    test('should_refuse_the_password_when_it_is_empty', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn(
        AccountMother.credentials(password: ''),
      );

      // Assert
      account.thenItFailsWith(
        const ValidationFailure({'/password': 'too-short'}),
      );
    });

    test('should_refuse_the_email_when_it_is_empty', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn(AccountMother.credentials(email: ''));

      // Assert
      account.thenItFailsWith(const ValidationFailure({'/email': 'too-short'}));
    });

    test('should_send_nothing_when_a_field_is_empty', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiSignsTheAccountIn();

      // Act
      await account.whenThePlayerSignsIn(
        AccountMother.credentials(email: '', password: ''),
      );

      // Assert
      account.thenNothingReachedTheApi();
    });
  });
}
