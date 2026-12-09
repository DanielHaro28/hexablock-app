import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:hexablock_app/config/remember_signed_in_account.dart';
import 'package:hexablock_app/config/signed_in_account.dart';

/// The sign-in that tells the app the account it made active, as a test
/// sees it (D-176, ESTRATEGIA-PRUEBAS §5.1, D-237).
///
/// A test only says what happens: `given…` sets how the sign-in ends and
/// returns this API so the calls chain; a single `when…` signs in; and
/// `then…` checks what the sign-in answered and which account the app
/// shows. The sign-in is a stub that answers what the test says (D-56).
final class RememberSignedInAccountTestApi {
  RememberSignedInAccountTestApi() {
    addTearDown(_account.dispose);
  }

  final _signIn = _StubSignIn();
  final _account = SignedInAccount(_NobodySignedIn());
  Either<AppFailure, Profile>? _result;

  /// The sign-in fails with [failure].
  RememberSignedInAccountTestApi givenTheSignInFails(AppFailure failure) {
    _signIn.answer = Left(failure);
    return this;
  }

  /// The player signs in.
  Future<void> whenThePlayerSignsIn() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await RememberSignedInAccount(_signIn, _account).execute(());
  }

  /// The app shows [account] as signed in, or the guest if `null`.
  void thenTheAppShows(Profile? account) => expect(_account.value, account);

  /// The sign-in answered [result], as if nothing came after it.
  void thenTheSignInAnswered(Either<AppFailure, Profile> result) =>
      expect(_result, result);
}

/// The device, with nobody signed in when the app opens.
final class _NobodySignedIn implements ICommandService<(), Profile?> {
  @override
  Future<Either<AppFailure, Profile?>> execute(() command) async =>
      const Right(null);
}

/// A sign-in that answers [answer].
final class _StubSignIn implements ICommandService<(), Profile> {
  Either<AppFailure, Profile> answer = Right(ProfileMother.account());

  @override
  Future<Either<AppFailure, Profile>> execute(() command) async => answer;
}
