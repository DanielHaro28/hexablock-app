import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../level.dart';
import '../level_catalog.dart';
import '../ports/level_repository.dart';

/// Asks which level follows [currentLevelId] in [game] (D-228, RN-COM-72).
final class NextLevelQuery {
  /// Query for the level after [currentLevelId] in [game].
  const NextLevelQuery(this.game, this.currentLevelId);

  /// The game and topology whose catalog is read.
  final GameKey game;

  /// The id of the level currently played.
  final String currentLevelId;
}

/// What follows the current level in the catalog (D-228).
sealed class NextLevelResolution {
  const NextLevelResolution();
}

/// Another level follows the current one in selection order.
final class NextLevelAvailable extends NextLevelResolution {
  /// The next level [levelId].
  const NextLevelAvailable(this.levelId);

  /// The id of the next level.
  final String levelId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NextLevelAvailable && levelId == other.levelId;

  @override
  int get hashCode => levelId.hashCode;
}

/// The current level is confirmed as the last one in the catalog.
final class LastLevelReached extends NextLevelResolution {
  /// No level follows the current one.
  const LastLevelReached();
}

/// The current level id is no longer present in the catalog.
final class CurrentLevelMissing extends NextLevelResolution {
  /// The current level is absent from the catalog.
  const CurrentLevelMissing();
}

/// Resolves the next level in catalog order from [_levels] (D-228, RN-COM-72).
final class ResolveNextLevelUseCase
    implements ICommandService<NextLevelQuery, NextLevelResolution> {
  /// Resolves next levels using [_levels].
  const ResolveNextLevelUseCase(this._levels);

  final ILevelRepository _levels;

  /// Resolves the level after [currentLevelId] from an already-loaded [catalog].
  static NextLevelResolution resolve(
    List<LevelDefinition> catalog,
    String currentLevelId,
  ) {
    final index = catalog.indexWhere((level) => level.id == currentLevelId);
    if (index < 0) return const CurrentLevelMissing();
    if (index + 1 < catalog.length) {
      return NextLevelAvailable(catalog[index + 1].id);
    }
    return const LastLevelReached();
  }

  @override
  Future<Either<AppFailure, NextLevelResolution>> execute(
    NextLevelQuery command,
  ) async {
    final catalog = await LevelCatalog(_levels).load(command.game);
    return Right(resolve(catalog, command.currentLevelId));
  }
}
