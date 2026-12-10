import 'package:hexa_application/hexa_application.dart';

/// A sign-up, sign-in, sign-out, import of the guest's progress, download
/// or sync that reads the jar counter again when it ends, so the counter
/// shows the balance of the active profile (RN-ECO-34 to 36, 40): the
/// screen and the use cases know nothing of it, as with
/// `ForgetRankingAfterProfileChange`.
///
/// [_reload] runs whatever [_change] answers: a sign-in can fail after it
/// made the account active, and a sync can fail after it kept the wallet of
/// one batch (RN-ECO-30). Reading the counter again only reads the device.
/// Nothing waits for it: the presenter shows the new balance when it has
/// read it.
final class ReloadWalletAfterChange<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  /// [_change], followed by [_reload].
  ReloadWalletAfterChange(this._change, this._reload);

  final ICommandService<TCommand, TResult> _change;
  final void Function() _reload;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _change.execute(command);
    _reload();
    return result;
  }
}
