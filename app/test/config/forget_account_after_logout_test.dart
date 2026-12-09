import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../support/forget_account_after_logout_test_api.dart';

/// `ForgetAccountAfterLogout`: once the account signed out, the settings
/// stop showing it, even if the player already left them (API-07,
/// RN-COM-89).
void main() {
  group('RN-COM-89', () {
    test(
      'should_stop_showing_the_account_when_the_player_signed_out',
      () async {
        // Arrange
        final logout = ForgetAccountAfterLogoutTestApi();

        // Act
        await logout.whenThePlayerSignsOut();

        // Assert
        logout
          ..thenNoAccountIsShown()
          ..thenTheSignOutAnswered(Right(ProfileMother.guest()));
      },
    );

    test('should_keep_showing_the_account_when_the_sign_out_failed', () async {
      // Arrange
      const failure = PersistenceFailure();
      final logout = ForgetAccountAfterLogoutTestApi().givenTheSignOutFails(
        failure,
      );

      // Act
      await logout.whenThePlayerSignsOut();

      // Assert
      logout
        ..thenTheAccountIsStillShown()
        ..thenTheSignOutAnswered(const Left(failure));
    });
  });
}
