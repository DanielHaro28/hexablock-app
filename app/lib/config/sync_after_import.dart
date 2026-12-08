import 'package:hexa_application/hexa_application.dart';

/// An import of the guest's progress that asks for a sync once it took
/// something (RN-COM-88, API-06): what the guest played reaches the server
/// without the screen or the use case knowing of the sync.
///
/// [_afterImporting] runs only when [_import] answers a `Right` with at
/// least one game and shape imported, and nothing waits for it: the player
/// goes on as soon as the import ends. Without a network, the results stay
/// pending until it comes back (`SyncCubit`, D-223).
final class SyncAfterImport implements ICommandService<(), int> {
  /// [_import], followed by [_afterImporting] when it imported something.
  SyncAfterImport(this._import, this._afterImporting);

  final ICommandService<(), int> _import;
  final void Function() _afterImporting;

  @override
  Future<Either<AppFailure, int>> execute(() command) async {
    final result = await _import.execute(command);
    if (result case Right(value: > 0)) _afterImporting();
    return result;
  }
}
