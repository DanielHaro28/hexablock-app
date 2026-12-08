import 'package:hexa_application/hexa_application.dart';

/// An import of the guest's progress that asks for a sync once it left
/// something to send (RN-COM-88, API-06): what the guest played reaches
/// the server without the screen or the use case knowing of the sync.
///
/// [_afterImporting] runs only when [_import] answers a `Right` where at
/// least one game and shape changed the account's progress
/// ([GuestImport.saved]), which happens only where the guest won a result,
/// now pending: if the account already beat the guest in all of them,
/// nothing is pending and no sync is asked for. Nothing waits for it: the
/// player goes on as soon as the import ends. Without a network, the
/// results stay pending until it comes back (`SyncCubit`, D-223).
final class SyncAfterImport
    implements ICommandService<ImportGuestProgress, GuestImport> {
  /// [_import], followed by [_afterImporting] when it left something to
  /// send.
  SyncAfterImport(this._import, this._afterImporting);

  final ICommandService<ImportGuestProgress, GuestImport> _import;
  final void Function() _afterImporting;

  @override
  Future<Either<AppFailure, GuestImport>> execute(
    ImportGuestProgress command,
  ) async {
    final result = await _import.execute(command);
    if (result case Right(value: GuestImport(saved: > 0))) _afterImporting();
    return result;
  }
}
