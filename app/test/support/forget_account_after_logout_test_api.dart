import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/forget_account_after_logout.dart';

/// The sign-out that stops showing the account in the settings, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1, API-07).
///
/// A test only says what happens: `given…` sets how the sign-out ends and
/// returns this API so the calls chain; a single `when…` signs out; and
/// `then…` checks what the sign-out answered and whether the settings still
/// show the account. The sign-out is a stub that answers what the test says
/// (D-56).
final class ForgetAccountAfterLogoutTestApi {
  final _logout = _StubLogout();
  Profile? _shown = ProfileMother.account();
  Either<AppFailure, Profile>? _result;

  /// The sign-out fails with [failure].
  ForgetAccountAfterLogoutTestApi givenTheSignOutFails(AppFailure failure) {
    _logout.answer = Left(failure);
    return this;
  }

  /// The player signs out.
  Future<void> whenThePlayerSignsOut() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await ForgetAccountAfterLogout(
      _logout,
      () => _shown = null,
    ).execute(());
  }

  /// The settings show no account.
  void thenNoAccountIsShown() => expect(_shown, isNull);

  /// The settings still show the account.
  void thenTheAccountIsStillShown() => expect(_shown, ProfileMother.account());

  /// The sign-out answered [result], as if nothing came after it.
  void thenTheSignOutAnswered(Either<AppFailure, Profile> result) =>
      expect(_result, result);
}

/// A sign-out that answers [answer].
final class _StubLogout implements ICommandService<(), Profile> {
  Either<AppFailure, Profile> answer = Right(ProfileMother.guest());

  @override
  Future<Either<AppFailure, Profile>> execute(() command) async => answer;
}
