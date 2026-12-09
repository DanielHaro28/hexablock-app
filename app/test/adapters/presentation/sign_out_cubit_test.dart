import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../support/sign_out_cubit_test_api.dart';

/// `SignOutCubit`: «Cerrar sesión» in the settings (API-07, RF-71).
void main() {
  group('RN-COM-89', () {
    test('should_play_as_the_guest_when_the_player_signs_out', () async {
      // Arrange
      final signOut = SignOutCubitTestApi().givenTheAccountIsSignedIn();

      // Act
      await signOut.whenThePlayerSignsOut();

      // Assert
      await signOut.thenThePlayerPlaysAsTheGuest();
    });

    test('should_show_no_failure_when_the_player_signs_out', () async {
      // Arrange
      final signOut = SignOutCubitTestApi().givenTheAccountIsSignedIn();

      // Act
      await signOut.whenThePlayerSignsOut();

      // Assert
      signOut
        ..thenTheFailureIs(null)
        ..thenItIsSigningOut(signingOut: false);
    });

    test('should_not_be_signing_out_when_the_settings_open', () {
      // Arrange
      final signOut = SignOutCubitTestApi().givenTheAccountIsSignedIn();

      // Act
      signOut.whenTheSettingsOpen();

      // Assert
      signOut
        ..thenItIsSigningOut(signingOut: false)
        ..thenTheFailureIs(null);
    });
  });

  group('SEC-MOB-04', () {
    test('should_forget_the_session_when_the_player_signs_out', () async {
      // Arrange
      final signOut = SignOutCubitTestApi().givenTheAccountIsSignedIn();

      // Act
      await signOut.whenThePlayerSignsOut();

      // Assert
      signOut.thenNoSessionIsKept();
    });

    test(
      'should_show_the_failure_when_the_session_cannot_be_forgotten',
      () async {
        // Arrange
        final signOut = SignOutCubitTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheSessionCannotBeForgotten();

        // Act
        await signOut.whenThePlayerSignsOut();

        // Assert
        signOut
          ..thenTheFailureIs(const PersistenceFailure())
          ..thenItIsSigningOut(signingOut: false);
      },
    );

    test(
      'should_keep_the_account_signed_in_when_the_session_cannot_be_forgotten',
      () async {
        // Arrange
        final signOut = SignOutCubitTestApi()
            .givenTheAccountIsSignedIn()
            .givenTheSessionCannotBeForgotten();

        // Act
        await signOut.whenThePlayerSignsOut();

        // Assert
        await signOut.thenTheAccountIsStillSignedIn();
      },
    );

    test('should_sign_out_once_when_the_player_taps_twice', () async {
      // Arrange
      final signOut = SignOutCubitTestApi().givenTheAccountIsSignedIn();

      // Act
      await signOut.whenThePlayerTapsSignOutTwice();

      // Assert
      signOut.thenTheSignOutRan(1);
    });
  });
}
