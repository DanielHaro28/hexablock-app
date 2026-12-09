import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../support/remember_signed_in_account_test_api.dart';

/// `RememberSignedInAccount`: the account that signs in or is created is
/// the one the settings show, and then they no longer offer to sign in
/// (API-02, D-237).
void main() {
  group('D-237', () {
    test('should_show_the_account_when_the_player_signed_in', () async {
      // Arrange
      final signIn = RememberSignedInAccountTestApi();

      // Act
      await signIn.whenThePlayerSignsIn();

      // Assert
      signIn
        ..thenTheAppShows(ProfileMother.account())
        ..thenTheSignInAnswered(Right(ProfileMother.account()));
    });

    test('should_keep_showing_the_guest_when_the_sign_in_failed', () async {
      // Arrange
      const failure = NetworkFailure(timeout: false);
      final signIn = RememberSignedInAccountTestApi().givenTheSignInFails(
        failure,
      );

      // Act
      await signIn.whenThePlayerSignsIn();

      // Assert
      signIn
        ..thenTheAppShows(null)
        ..thenTheSignInAnswered(const Left(failure));
    });
  });
}
