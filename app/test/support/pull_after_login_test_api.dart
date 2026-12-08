import 'package:flutter_test/flutter_test.dart';
import 'package:hexa_application/hexa_application.dart';
import 'package:hexablock_app/config/pull_after_login.dart';

/// The sign-in that asks for the download of the progress, as a test sees
/// it (D-176, ESTRATEGIA-PRUEBAS §5.1, D-224).
///
/// A test only says what happens: `given…` sets how the sign-in ends and
/// returns this API so the calls chain; a single `when…` signs in; and
/// `then…` checks what the sign-in answered and how many downloads were
/// asked for. The sign-in is a stub that answers what the test says
/// (D-56).
final class PullAfterLoginTestApi {
  final _login = _StubLogin();
  int _downloads = 0;
  Either<AppFailure, int>? _result;

  /// The sign-in fails with [failure].
  PullAfterLoginTestApi givenTheSignInFails(AppFailure failure) {
    _login.answer = Left(failure);
    return this;
  }

  /// The player signs in.
  Future<void> whenThePlayerSignsIn() async {
    if (_result != null) {
      throw StateError('a test has a single when… (Khorikov, p. 43-44)');
    }
    _result = await PullAfterLogin(_login, () => _downloads++).execute(());
  }

  /// A download was asked for [times] times.
  void thenADownloadWasAsked(int times) => expect(_downloads, times);

  /// The sign-in answered [result], as if nothing came after it.
  void thenTheSignInAnswered(Either<AppFailure, int> result) =>
      expect(_result, result);
}

/// A sign-in that answers [answer].
final class _StubLogin implements ICommandService<(), int> {
  Either<AppFailure, int> answer = const Right(1);

  @override
  Future<Either<AppFailure, int>> execute(() command) async => answer;
}
