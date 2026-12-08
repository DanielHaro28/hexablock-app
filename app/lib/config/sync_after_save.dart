import 'package:hexa_application/hexa_application.dart';

/// A save of the progress that asks for a sync once it saved (RF-72,
/// D-223): the progress of a game that ended goes out without the screen
/// or the use cases knowing of the sync.
///
/// [_afterSaving] runs only when [_save] answers a `Right`, and nothing
/// waits for it: the game goes on as if the sync did not exist
/// (RN-COM-86). With a guest, or without a network, the sync sends nothing
/// (D-174, RN-COM-85).
final class SyncAfterSave<TCommand, TResult>
    implements ICommandService<TCommand, TResult> {
  /// [_save], followed by [_afterSaving] when it saved.
  SyncAfterSave(this._save, this._afterSaving);

  final ICommandService<TCommand, TResult> _save;
  final void Function() _afterSaving;

  @override
  Future<Either<AppFailure, TResult>> execute(TCommand command) async {
    final result = await _save.execute(command);
    if (result is Right<AppFailure, TResult>) _afterSaving();
    return result;
  }
}
