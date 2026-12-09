import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_test_support/hexa_test_support.dart';

import '../support/signed_in_account_test_api.dart';

/// `SignedInAccount`: the settings show the account that signed in before
/// the app closed, so it can sign out (API-07, D-238).
void main() {
  group('D-238', () {
    test(
      'should_show_the_account_when_it_signed_in_before_the_app_closed',
      () async {
        // Arrange
        final account = SignedInAccountTestApi()
            .givenTheAccountSignedInBefore();

        // Act
        await account.whenTheAppOpens();

        // Assert
        account.thenTheSettingsShow(ProfileMother.account());
      },
    );

    test('should_show_the_guest_when_nobody_signed_in', () async {
      // Arrange
      final account = SignedInAccountTestApi();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenTheSettingsShowTheGuest();
    });

    test('should_show_the_guest_when_the_profile_cannot_be_read', () async {
      // Arrange
      final account = SignedInAccountTestApi()
          .givenTheAccountSignedInBefore()
          .givenTheProfileCannotBeRead();

      // Act
      await account.whenTheAppOpens();

      // Assert
      account.thenTheSettingsShowTheGuest();
    });

    test(
      'should_show_the_guest_when_the_player_signed_out_while_it_was_read',
      () async {
        // Arrange: the reading saw the account, but it is old once the
        // player signed out
        final account = SignedInAccountTestApi()
            .givenTheAccountSignedInBefore();

        // Act
        await account.whenThePlayerSignsOutWhileItIsRead();

        // Assert
        account.thenTheSettingsShowTheGuest();
      },
    );
  });
}
