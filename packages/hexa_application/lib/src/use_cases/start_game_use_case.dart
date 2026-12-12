import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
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
  const StartNew(this.newGame);

  /// The options of the new game.
  final NewGameOptions newGame;
}

/// The saved game, which comes back paused (RN-COM-34).
final class ContinueSaved extends StartOptions {
  /// Continue the saved game.
  const ContinueSaved();
}

/// Starts a game of any variant (RF-01, RNF-07) and installs it into
/// [_activeSession] (T-32).
final class StartGameUseCase<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<StartOptions, GameSnapshot<C, TState>> {
  /// Starts games of [_family], saved in [_savedGames] under the profile
  /// that [_owner] pins when the screen opens (D-243), with the
  /// levels of [levels] if the game is played by levels (D-167).
  StartGameUseCase(
    this._family,
    this._savedGames,
    this._owner,
    this._activeSession, {
    this._levels,
  });

  /// The [RuleFailure] code when there is no saved game to continue.
  static const noSavedGame = 'no-saved-game';

  /// The [RuleFailure] code when the chosen level is no longer there (D-167).
  static const levelNotFound = 'level-not-found';

  final VariantFamily<C, TCell, TMove, TState> _family;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;
  final ILevelRepository? _levels;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    StartOptions command,
  ) async {
    if (_activeSession.isDisposed) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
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
        // Settle an outstanding victory choice only after the replacement exists.
        final current = _activeSession.currentSession;
        final completion = _activeSession.currentCompletion;
        if (current != null &&
            completion != null &&
            completion.awaitingPayment) {
          final settled = await completion.choose(current.engine.state);
          if (settled case Left(:final value)) {
            await _activeSession.closeDetached(session);
            return Left(value);
          }
        } else {
          // After creating it, so a failure keeps the saved game (RN-COM-35).
          _savedGames.delete(key);
        }
        final snapshot = await _activeSession.install(session);
        if (snapshot == null) {
          return const Left(RuleFailure(ActiveGameSession.noActiveSession));
        }
        return Right(snapshot);
      case ContinueSaved():
        final saved = await _savedGames.load(key);
        if (saved == null) return const Left(RuleFailure(noSavedGame));
        final session = _family.continueSession(saved);
        final snapshot = await _activeSession.install(session);
        if (snapshot == null) {
          return const Left(RuleFailure(ActiveGameSession.noActiveSession));
        }
        return Right(snapshot);
    }
  }

  /// Whether [levelId] is still among the levels of the game.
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
