import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../guest_import.dart';
import '../ports/progress_repository.dart';

/// Whether the guest has progress on the device to import, for the app to
/// ask the player after a sign-in (RN-COM-88, D-05). It needs no session.
///
/// It answers whether the guest has any progress, not whether the import
/// would take some: a section the import cannot consolidate stays with
/// the guest (D-226), so the question would come back on every sign-in.
/// No variant leads there today, since each game keeps either a record or
/// levels and every game by levels has its rule of the best attempt; it
/// would take a game by levels registered without its rule. Then nothing
/// is lost, the guest keeps it.
final class HasGuestProgressUseCase
    implements ICommandService<CheckGuestProgress, bool> {
  /// Reads the guest's progress from [_progress] (D-225).
  HasGuestProgressUseCase(this._progress);

  final IProgressRepository _progress;

  @override
  Future<Either<AppFailure, bool>> execute(CheckGuestProgress command) async =>
      Right((await _progress.all(ProfileId.guest)).isNotEmpty);
}
