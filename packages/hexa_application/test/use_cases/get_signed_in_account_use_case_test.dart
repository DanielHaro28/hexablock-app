import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('D-238', () {
    test(
      'should_show_the_account_when_it_is_signed_in_with_a_valid_session',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheAccountIsSignedIn();

        // Act
        await account.whenTheAppOpens();

        // Assert
        account.thenTheAccountShownIs(ProfileMother.account());
      },
    );

    test('should_show_no_account_when_the_guest_plays', () async {
      // Arrange
      final account = AccountTestApi();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenNoAccountIsShown();
    });

    test('should_show_no_account_when_its_session_expired', () async {
      // Arrange: it signs in again (RN-COM-87, D-237)
      final account = AccountTestApi().givenTheSessionOfTheAccountExpired();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenNoAccountIsShown();
    });

    test('should_show_no_account_when_its_session_was_not_kept', () async {
      // Arrange: it signs in again (D-174, D-237)
      final account = AccountTestApi().givenTheAccountHasNoSession();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenNoAccountIsShown();
    });

    test('should_show_no_account_when_the_guest_plays_with_a_session_left_on_the_device', () async {
      // Arrange (D-236)
      final account = AccountTestApi().givenASessionIsLeftOnTheDevice();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenNoAccountIsShown();
    });

    test('should_show_no_account_when_the_player_signed_out', () async {
      // Arrange
      final account = AccountTestApi().givenTheAccountIsSignedIn();
      await account.whenThePlayerSignsOut();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenNoAccountIsShown();
    });
  });
}
