import 'package:hexa_application/hexa_application.dart';

/// A sign-in that asks for the download of the progress of the account once
/// it signed in (RN-COM-90, D-224): the progress of the account comes down
/// without the screen or the use cases knowing of the download.
///
/// [_afterSigningIn] runs only when [_login] answers a `Right`, and nothing
/// waits for it: the player goes on as soon as the sign-in ends. Without a
/// network, the download waits until it comes back (`SyncCubit`, D-224).
final class PullAfterLogin<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  /// [_login], followed by [_afterSigningIn] when it signed in.
  PullAfterLogin(this._login, this._afterSigningIn);

  final ICommandService<TCommand, TResult> _login;
  final void Function() _afterSigningIn;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _login.execute(command);
    if (result is Right<AppFailure, TResult>) _afterSigningIn();
    return result;
  }
}
