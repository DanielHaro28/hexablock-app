import 'package:hexa_application/hexa_application.dart';

/// A sign-out that stops showing the account in the settings once it signed
/// out (API-07, RN-COM-89): `SignedInAccount` is cleared where the use case
/// ends, not by the screen, so it is cleared even if the player left the
/// settings before the sign-out ended.
///
/// [_afterSigningOut] runs only when [_logout] answers a `Right`: if the
/// session could not be forgotten, the account is still signed in and still
/// shown.
final class ForgetAccountAfterLogout<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  /// [_logout], followed by [_afterSigningOut] when it signed out.
  ForgetAccountAfterLogout(this._logout, this._afterSigningOut);

  final ICommandService<TCommand, TResult> _logout;
  final void Function() _afterSigningOut;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _logout.execute(command);
    if (result is Right<AppFailure, TResult>) _afterSigningOut();
    return result;
  }
}
