import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

void main() {
  group('SEC-MOB-04', () {
    test('should_forget_the_session_when_the_player_signs_out', () async {
      // Arrange
      final account = AccountTestApi().givenTheAccountIsSignedIn();

      // Act
      await account.whenThePlayerSignsOut();

      // Assert
      account.thenNoSessionIsKept();
    });

    test(
      'should_let_the_error_through_when_the_session_cannot_be_forgotten',
      () async {
        // Arrange
        final account = AccountTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheSessionCannotChange();

        // Act
        await account.whenThePlayerSignsOut();

        // Assert
        account.thenTheRefusalComesThrough(const PersistenceException());
      },
    );

    test(
      'should_keep_the_account_active_when_the_session_cannot_be_forgotten',
      () async {
        // Arrange
        final account = AccountTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheSessionCannotChange();

        // Act
        await account.whenThePlayerSignsOut();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.account());
      },
    );
  });

  group('RN-COM-89', () {
    test('should_stay_the_guest_when_the_guest_signs_out', () async {
      // Arrange: nobody signed in, as when the player signs out twice
      final account = AccountTestApi();

      // Act
      await account.whenThePlayerSignsOut();

      // Assert
      account.thenThePlayerPlaysAs(ProfileMother.guest());
    });

    test('should_play_as_the_guest_when_the_player_signs_out', () async {
      // Arrange
      final account = AccountTestApi().givenTheAccountIsSignedIn();

      // Act
      await account.whenThePlayerSignsOut();

      // Assert
      account.thenThePlayerPlaysAs(ProfileMother.guest());
    });

    test(
      'should_make_the_guest_the_active_profile_when_the_player_signs_out',
      () async {
        // Arrange
        final account = AccountTestApi().givenTheAccountIsSignedIn();

        // Act
        await account.whenThePlayerSignsOut();

        // Assert
        await account.thenTheActiveProfileIs(ProfileMother.guest());
      },
    );

    test('should_keep_the_profile_of_the_account_on_the_device_when_the_player_signs_out', () async {
      // Arrange
      final account = AccountTestApi().givenTheAccountIsSignedIn();

      // Act
      await account.whenThePlayerSignsOut();

      // Assert
      account.thenTheDeviceStillHas(ProfileMother.account());
    });

    test('should_send_nothing_to_the_api_when_the_player_signs_out', () async {
      // Arrange
      final account = AccountTestApi().givenTheAccountIsSignedIn();

      // Act
      await account.whenThePlayerSignsOut();

      // Assert
      account.thenNothingReachedTheApi();
    });
  });
}
