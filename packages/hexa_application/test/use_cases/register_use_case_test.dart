import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('RF-70', () {
    test(
      'should_sign_the_player_in_with_the_new_account_when_the_api_creates_it',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenThePlayerIsSignedInAs(ProfileMother.account());
      },
    );

    test(
      'should_make_the_account_the_active_profile_when_the_api_creates_it',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.account());
      },
    );

    test(
      'should_send_what_the_player_wrote_when_the_password_is_long_enough',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenTheApiWasAskedFor(AccountMother.newAccount());
      },
    );
  });

  group('SEC-MOB-01', () {
    test('should_keep_the_session_when_the_api_creates_the_account', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenTheSessionKeptIs(SessionMother.of());
    });
  });

  group('D-52', () {
    for (final (name, length, code) in [
      ('has_14_characters', 14, 'too-short'),
      ('has_129_characters', 129, 'too-long'),
    ]) {
      test(
        'should_say_what_is_wrong_with_the_password_when_it_$name',
        () async {
          // Arrange
          final account = AccountTestApi().givenTheApiCreatesTheAccount();

          // Act
          await account.whenThePlayerRegisters(
            AccountMother.newAccount(
              password: AccountMother.passwordOf(length),
            ),
          );

          // Assert
          account.thenItFailsWith(ValidationFailure({'/password': code}));
        },
      );
    }

    test(
      'should_send_nothing_to_the_api_when_the_password_is_too_short',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters(
          AccountMother.newAccount(password: AccountMother.passwordOf(14)),
        );

        // Assert
        account.thenNothingReachedTheApi();
      },
    );

    for (final length in [15, 128]) {
      test('should_send_the_account_when_the_password_has_$length'
          '_characters', () async {
        // Arrange
        final account = AccountTestApi().givenTheApiCreatesTheAccount();
        final newAccount = AccountMother.newAccount(
          password: AccountMother.passwordOf(length),
        );

        // Act
        await account.whenThePlayerRegisters(newAccount);

        // Assert
        account.thenTheApiWasAskedFor(newAccount);
      });
    }

    test(
      'should_count_an_emoji_as_one_character_when_it_checks_the_length',
      () async {
        // Arrange: 14 letters and an emoji of two UTF-16 units
        final account = AccountTestApi().givenTheApiCreatesTheAccount();
        final newAccount = AccountMother.newAccount(
          password: '${AccountMother.passwordOf(14)}🐢',
        );

        // Act
        await account.whenThePlayerRegisters(newAccount);

        // Assert
        account.thenTheApiWasAskedFor(newAccount);
      },
    );
  });

  group('RN-COM-109', () {
    test(
      'should_let_the_refusal_through_when_the_display_name_is_taken',
      () async {
        // Arrange
        const taken = ConflictException('display-name-taken');
        final account = AccountTestApi().givenTheApiRefuses(taken);

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenTheRefusalComesThrough(taken);
      },
    );

    test(
      'should_keep_the_guest_signed_in_when_the_api_refuses_the_account',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheApiRefuses(
          const ConflictException('display-name-taken'),
        );

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.guest());
      },
    );

    test('should_keep_no_session_when_the_api_refuses_the_account', () async {
      // Arrange
      final account = AccountTestApi().givenTheApiRefuses(
        const ConflictException('display-name-taken'),
      );

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenNoSessionIsKept();
    });
  });

  group('D-174', () {
    test(
      'should_let_the_error_through_when_the_session_cannot_be_kept',
      () async {
        // Arrange: the API creates the account, the secure storage fails;
        // the player signs in later to get a session
        final account = AccountTestApi()
            .givenTheApiCreatesTheAccount()
            .givenTheSessionCannotChange();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenTheRefusalComesThrough(const PersistenceException());
      },
    );
  });

  group('D-236', () {
    test('should_keep_no_session_when_the_profile_cannot_be_activated_after_a_session_was_left', () async {
      // Arrange: a session was left and the database fails, so
      // no profile is ever active with the session of another account
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiCreatesTheAccount()
          .givenTheProfileCannotBeActivated();

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenNoSessionIsKept();
    });

    test('should_keep_the_session_left_when_the_api_refuses', () async {
      // Arrange: the gateway goes first, so a refusal changes nothing
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiRefuses(
            const ValidationException({'/email': 'email-taken'}),
          );

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenTheSessionKeptIs(
        SessionMother.of(accessToken: AccountTestApi.previousToken),
      );
    });

    test('should_keep_the_new_session_when_the_player_registers_over_a_session_left', () async {
      // Arrange
      final account = AccountTestApi()
          .givenASessionIsLeftOnTheDevice()
          .givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenTheSessionKeptIs(SessionMother.of());
    });
  });

  group('D-237', () {
    test(
      'should_refuse_when_the_player_registers_with_another_account_signed_in',
      () async {
        // Arrange: that account signs out first, so no sync of its own
        // results is ever sent with the token of the new one
        final account = AccountTestApi()
            .givenAnotherAccountIsSignedIn()
            .givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenItFailsWith(const RuleFailure(SignInRule.signedIn));
      },
    );

    test('should_send_nothing_when_the_player_registers_with_another_account_signed_in', () async {
      // Arrange
      final account = AccountTestApi()
          .givenAnotherAccountIsSignedIn()
          .givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenNothingReachedTheApi();
    });

    test('should_keep_the_session_signed_in_when_the_player_registers_with_another_account_signed_in', () async {
      // Arrange
      final account = AccountTestApi()
          .givenAnotherAccountIsSignedIn()
          .givenTheApiCreatesTheAccount();

      // Act
      await account.whenThePlayerRegisters();

      // Assert
      account.thenTheSessionKeptIs(
        SessionMother.of(accessToken: AccountTestApi.previousToken),
      );
    });

    test(
      'should_let_the_player_register_when_the_session_of_the_account_expired',
      () async {
        // Arrange: the app asks to sign in again (RN-COM-87)
        final account = AccountTestApi()
            .givenTheSessionOfTheAccountExpired()
            .givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenTheSessionKeptIs(SessionMother.of());
      },
    );

    test(
      'should_let_the_player_register_when_the_account_has_no_session',
      () async {
        // Arrange: keeping the session failed before (D-174)
        final account = AccountTestApi()
            .givenTheAccountHasNoSession()
            .givenTheApiCreatesTheAccount();

        // Act
        await account.whenThePlayerRegisters();

        // Assert
        account.thenTheSessionKeptIs(SessionMother.of());
      },
    );
  });
}
