import 'package:hexa_application/hexa_application.dart';

import 'signed_in_account.dart';

/// A sign-in or a sign-up that tells [SignedInAccount] the account it made
/// active (API-02, D-237), like `PullAfterLogin` asks for its download
/// (D-224).
///
/// The app hears of the account when the use case answers, not when the
/// screen shows it: an answer that comes while the screen is gone still
/// reaches the settings.
final class RememberSignedInAccount<TCommand>
    implements ICommandService<TCommand, Profile> {
  /// [_signIn], whose account goes to [_account] when it answers a `Right`.
  RememberSignedInAccount(this._signIn, this._account);

  final ICommandService<TCommand, Profile> _signIn;
  final SignedInAccount _account;

  @override
  Future<Either<AppFailure, Profile>> execute(TCommand command) async {
    final result = await _signIn.execute(command);
    if (result case Right(value: final account)) _account.value = account;
    return result;
  }
}
