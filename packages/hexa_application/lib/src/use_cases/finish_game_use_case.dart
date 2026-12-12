import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../ports/saved_game_repository.dart';
import '../ports/unit_of_work.dart';
import '../progress.dart';
import 'save_progress_use_case.dart';

/// Confirms an unpaid terminal turn. The enclosing aspect returns a failure
/// only after the transaction has rolled back (D-161, RNF-35).
final class FinishGameUseCase<TState>
    implements ICommandService<GameResult?, VariantProgress?> {
  FinishGameUseCase(this._games, this._key, this._unit, this._save);

  final ISavedGameRepository<TState> _games;
  final SavedGameKey _key;
  final IUnitOfWork _unit;
  final SaveProgressUseCase _save;

  @override
  Future<Either<AppFailure, VariantProgress?>> execute(GameResult? command) =>
      _games.ordered(
        _key,
        () => _unit.run(() async {
          final kept = command == null
              ? null
              : await _save.consolidateFor(_key.profile, command);
          await _games.writeImmediately(_key, null);
          return Right(kept);
        }),
      );
}
