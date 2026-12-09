import 'package:hexa_application/hexa_application.dart';

/// A sign-up, sign-in or sign-out that forgets the ranking pages kept for
/// offline use when it ends (H-04, RN-COM-106, RN-COM-107).
///
/// A kept page carries the `me` of the profile that downloaded it (D-212).
/// Without this, a guest or another account with no connection would see
/// the position of the account that signed out (RN-COM-89, SEC-API-01).
/// The pages are forgotten where the use case ends, like
/// `ForgetAccountAfterLogout` (D-224), so the ranking screen and the use
/// cases know nothing of it; a page still on its way is not kept either
/// (`ILeaderboardCache.generation`, D-246).
///
/// [_forget] runs whatever [_change] answers: a sign-in can fail after it
/// made the account active, and forgetting only costs the offline ranking
/// until the next download (D-246).
final class ForgetRankingAfterProfileChange<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  /// [_change], followed by [_forget].
  ForgetRankingAfterProfileChange(this._change, this._forget);

  final ICommandService<TCommand, TResult> _change;
  final void Function() _forget;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _change.execute(command);
    _forget();
    return result;
  }
}
