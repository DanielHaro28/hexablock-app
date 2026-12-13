import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../game_owner.dart';
import '../ports/profile_repository.dart';
import '../ports/progress_repository.dart';
import '../progress.dart';

/// Reads the progress of the owner in a game, so the game screen
/// shows the record or completed levels (RN-COM-80, RN-HL-70).
final class GetProgressUseCase
    implements ICommandService<GameKey, VariantProgress?> {
  /// Reads the progress of the pinned owner, or the active profile on Home.
  GetProgressUseCase(this._progress, this._profiles, {this._owner});

  final GameOwner? _owner;

  final IProgressRepository _progress;
  final IProfileRepository _profiles;

  @override
  Future<Either<AppFailure, VariantProgress?>> execute(GameKey command) async {
    final profile = _owner?.key.profile ?? (await _profiles.active()).id;
    return Right(await _progress.load(profile, command));
  }
}
