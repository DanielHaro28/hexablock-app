import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/progress_repository.dart';

/// Whether the guest has progress on the device to import, for the app to
/// ask the player after a sign-in (RN-COM-88, D-05). It needs no session.
final class HasGuestProgressUseCase implements ICommandService<(), bool> {
  /// Reads the guest's progress from [_progress] (D-225).
  HasGuestProgressUseCase(this._progress);

  final IProgressRepository _progress;

  @override
  Future<Either<AppFailure, bool>> execute(() command) async =>
      Right((await _progress.all(ProfileId.guest)).isNotEmpty);
}
