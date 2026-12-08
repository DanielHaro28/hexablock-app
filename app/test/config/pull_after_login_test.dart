import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';

import '../support/pull_after_login_test_api.dart';

/// `PullAfterLogin`: an account that signed in asks for the download of its
/// progress (RN-COM-90, D-224).
void main() {
  group('D-224', () {
    test('should_ask_for_a_download_when_the_player_signed_in', () async {
      // Arrange
      final login = PullAfterLoginTestApi();

      // Act
      await login.whenThePlayerSignsIn();

      // Assert
      login
        ..thenADownloadWasAsked(1)
        ..thenTheSignInAnswered(const Right(1));
    });

    test('should_not_ask_for_a_download_when_the_sign_in_failed', () async {
      // Arrange
      const failure = NetworkFailure(timeout: false);
      final login = PullAfterLoginTestApi().givenTheSignInFails(failure);

      // Act
      await login.whenThePlayerSignsIn();

      // Assert
      login
        ..thenADownloadWasAsked(0)
        ..thenTheSignInAnswered(const Left(failure));
    });
  });
}
