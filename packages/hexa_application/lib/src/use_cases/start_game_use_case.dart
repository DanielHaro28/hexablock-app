import 'package:hexa_engine/hexa_engine.dart';

import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_owner.dart';
import '../level.dart';
import '../ports/level_repository.dart';
import '../ports/saved_game_repository.dart';

/// How a game starts: anew or from the saved one (ARQ-03 §3).
sealed class StartOptions {
  const StartOptions();
}

/// A new game with [newGame] (D-124).
final class StartNew extends StartOptions {
  /// A new game with [newGame].
  const StartNew(this.newGame, {this.beforeReplace});

  /// Settle an outstanding victory only after the replacement exists.
  /// A successful settlement performs its own saved-game removal.
  final Future<Either<AppFailure, ()>> Function()? beforeReplace;

  /// The options of the new game.
  final NewGameOptions newGame;
}

/// The saved game, which comes back paused (RN-COM-34).
final class ContinueSaved extends StartOptions {
  /// Continue the saved game.
  const ContinueSaved();
}

/// Starts a game of any variant (RF-01, RNF-07).
///
/// It sees the variant only as a [VariantFamily], so there is one use case
/// for every game. A new game replaces the saved one (RN-COM-35); a
/// saved game continues paused (RN-COM-34, D-111); with none to continue,
/// it returns a [RuleFailure] with [noSavedGame] (D-161).
///
/// A new game of a level first looks the level up among the bundled and
/// downloaded ones: if it is no longer there (the server withdrew or
/// changed it after the list was shown, LVL-02, RN-COM-115), it returns a
/// [RuleFailure] with [levelNotFound] and keeps the saved game (D-167). The
/// factory's [ArgumentError] for an unknown level is left for programming
/// errors (D-125).
final class StartGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements
        ICommandService<StartOptions, GameSession<C, TCell, TMove, TState>> {
  /// Starts games of [_family], saved in [_savedGames] under the profile
  /// that [_owner] pins when the screen opens (D-243), with the
  /// levels of [levels] if the game is played by levels (D-167).
  StartGameUseCase(this._family, this._savedGames, this._owner, {this._levels});

  /// The [RuleFailure] code when there is no saved game to continue.
  static const noSavedGame = 'no-saved-game';

  /// The [RuleFailure] code when the chosen level is no longer there
  /// (D-167).
  static const levelNotFound = 'level-not-found';

  final VariantFamily<C, TCell, TMove, TState> _family;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final ILevelRepository? _levels;

  @override
  Future<Either<AppFailure, GameSession<C, TCell, TMove, TState>>> execute(
    StartOptions command,
  ) async {
    // The profile active now owns the game that starts (D-243).
    final key = await _owner.resolve();
    if (key == null) {
      return const Left(RuleFailure(GameOwner.changed));
    }
    switch (command) {
      case StartNew(:final newGame):
        if (newGame.levelId case final levelId?
            when !await _levelExists(levelId)) {
          return const Left(RuleFailure(levelNotFound));
        }
        final session = _family.createSession(newGame);
        // After creating it, so a failure keeps the saved game (RN-COM-35).
        final settle = command.beforeReplace;
        if (settle == null) {
          _savedGames.delete(key);
        } else {
          final settled = await settle();
          if (settled case Left(:final value)) {
            await session.engine.close();
            return Left(value);
          }
        }
        return Right(session);
      case ContinueSaved():
        final saved = await _savedGames.load(key);
        if (saved == null) return const Left(RuleFailure(noSavedGame));
        return Right(_family.continueSession(saved));
    }
  }

  /// Whether [levelId] is still among the levels of the game. Without a
  /// level repository the game is not played by levels, so a level id is
  /// left for the factory to reject (D-125).
  Future<bool> _levelExists(String levelId) async {
    final levels = _levels;
    if (levels == null) return true;
    final all = joinLevels(
      await levels.bundled(_owner.game),
      await levels.downloaded(_owner.game),
    );
    return all.any((level) => level.id == levelId);
  }
}
