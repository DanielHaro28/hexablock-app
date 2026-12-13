import 'package:hexa_engine/hexa_engine.dart';

import '../active_game_session.dart';
import '../command_service.dart';
import '../either.dart';
import '../errors.dart';
import '../game_keys.dart';
import '../game_owner.dart';
import '../level.dart';
import '../level_catalog.dart';
import '../ports/level_repository.dart';
import '../ports/saved_game_repository.dart';

/// Builds the [VariantFamily] of a level-based variant from the catalog
/// snapshot read at game start (D-188, RN-COM-72).
typedef VariantFamilyOfLevels<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = VariantFamily<C, TCell, TMove, TState> Function(
  List<LevelDefinition> levels,
);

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
    VariantFamily<C, TCell, TMove, TState> family,
    this._savedGames,
    this._owner,
    this._activeSession, {
    ILevelRepository? levels,
  }) : _familySource = _FixedFamily(family, levels);

  /// Starts games of a level-based variant whose family is built by
  /// [familyOf] from a single snapshot of [levels] read on [StartNew]
  /// (D-188, RN-COM-72).
  ///
  /// Continuing a saved game ([ContinueSaved]) does not read [levels];
  /// [familyOf] receives `const []` and preserves the level version stored in
  /// the saved state (RN-COM-115).
  ///
  /// When [onCatalogLoaded] is provided, it receives the loaded catalog once a
  /// [StartNew] session is installed so downstream exits do not re-read
  /// [levels] (D-228), or `null` when a [ContinueSaved] session is installed
  /// so any previous handoff for the game is cleared.
  StartGameUseCase.forLevels(
    VariantFamilyOfLevels<C, TCell, TMove, TState> familyOf,
    ILevelRepository levels,
    this._savedGames,
    this._owner,
    this._activeSession, {
    void Function(GameKey game, List<LevelDefinition>? catalog)?
    onCatalogLoaded,
  }) : _familySource = _CatalogFamily(familyOf, levels, onCatalogLoaded);

  /// The [RuleFailure] code when there is no saved game to continue.
  static const noSavedGame = 'no-saved-game';

  /// The [RuleFailure] code when the chosen level is no longer there (D-167).
  static const levelNotFound = 'level-not-found';

  final _FamilySource<C, TCell, TMove, TState> _familySource;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final ActiveGameSession<C, TCell, TMove, TState> _activeSession;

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
        final prepared = await _familySource.prepare(
          _owner,
          _activeSession,
          key,
          newGame.levelId,
        );
        final ({
          VariantFamily<C, TCell, TMove, TState> family,
          List<LevelDefinition>? catalog,
        })
        loaded;
        switch (prepared) {
          case Right(value: final value):
            loaded = value;
          case Left(value: final failure):
            return Left(failure);
        }
        final session = loaded.family.createSession(newGame);
        var installed = false;
        try {
          // Settle an outstanding victory choice only after the replacement exists.
          final current = _activeSession.currentSession;
          final completion = _activeSession.currentCompletion;
          final void Function()? onAccepted;
          if (current != null &&
              completion != null &&
              completion.awaitingPayment) {
            final settled = await completion.choose(current.engine.state);
            if (settled case Left(:final value)) {
              return Left(value);
            }
            if (_activeSession.isDisposed) {
              return const Left(RuleFailure(ActiveGameSession.noActiveSession));
            }
            onAccepted = null;
          } else {
            // Delete only once the replacement is accepted (RN-COM-35, D-110).
            onAccepted = () => _savedGames.delete(key);
          }
          final snapshot = await _activeSession.install(
            session,
            onAccepted: onAccepted,
          );
          if (snapshot == null) {
            return const Left(RuleFailure(ActiveGameSession.noActiveSession));
          }
          installed = true;
          if (loaded.catalog case final catalog?) {
            _familySource.notifyCatalog(key.game, catalog);
          }
          return Right(snapshot);
        } finally {
          if (!installed) {
            await _activeSession.closeDetached(session);
          }
        }
      case ContinueSaved():
        final saved = await _savedGames.load(key);
        if (saved == null) return const Left(RuleFailure(noSavedGame));
        if (_activeSession.isDisposed) {
          return const Left(RuleFailure(ActiveGameSession.noActiveSession));
        }
        final family = _familySource.continueFamily();
        final session = family.continueSession(saved);
        var installed = false;
        try {
          final snapshot = await _activeSession.install(session);
          if (snapshot == null) {
            return const Left(RuleFailure(ActiveGameSession.noActiveSession));
          }
          installed = true;
          _familySource.notifyCatalog(key.game, null);
          return Right(snapshot);
        } finally {
          if (!installed) {
            await _activeSession.closeDetached(session);
          }
        }
    }
  }
}

sealed class _FamilySource<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> {
  const _FamilySource(this.levels);

  final ILevelRepository? levels;

  Future<
    Either<
      AppFailure,
      ({
        VariantFamily<C, TCell, TMove, TState> family,
        List<LevelDefinition>? catalog,
      })
    >
  >
  prepare(
    GameOwner owner,
    ActiveGameSession<C, TCell, TMove, TState> activeSession,
    SavedGameKey key,
    String? levelId,
  ) async {
    final repo = levels;
    final catalog = repo == null
        ? null
        : await LevelCatalog(repo).load(owner.game);
    if (levelId != null &&
        catalog != null &&
        !catalog.any((level) => level.id == levelId)) {
      return const Left(RuleFailure(StartGameUseCase.levelNotFound));
    }
    if (catalog != null && await owner.resolve() != key) {
      return const Left(RuleFailure(GameOwner.changed));
    }
    if (activeSession.isDisposed) {
      return const Left(RuleFailure(ActiveGameSession.noActiveSession));
    }
    return Right((family: buildFamily(catalog ?? const []), catalog: catalog));
  }

  VariantFamily<C, TCell, TMove, TState> buildFamily(
    List<LevelDefinition> catalog,
  );

  VariantFamily<C, TCell, TMove, TState> continueFamily() =>
      buildFamily(const []);

  void notifyCatalog(GameKey game, List<LevelDefinition>? catalog) {}
}

final class _FixedFamily<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends _FamilySource<C, TCell, TMove, TState> {
  const _FixedFamily(this.family, super.levels);

  final VariantFamily<C, TCell, TMove, TState> family;

  @override
  VariantFamily<C, TCell, TMove, TState> buildFamily(
    List<LevelDefinition> catalog,
  ) => family;
}

final class _CatalogFamily<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    extends _FamilySource<C, TCell, TMove, TState> {
  const _CatalogFamily(
    this.familyOf,
    ILevelRepository levels,
    this.onCatalogLoaded,
  ) : super(levels);

  final VariantFamilyOfLevels<C, TCell, TMove, TState> familyOf;
  final void Function(GameKey game, List<LevelDefinition>? catalog)?
  onCatalogLoaded;

  @override
  VariantFamily<C, TCell, TMove, TState> buildFamily(
    List<LevelDefinition> catalog,
  ) => familyOf(catalog);

  @override
  void notifyCatalog(GameKey game, List<LevelDefinition>? catalog) {
    onCatalogLoaded?.call(game, catalog);
  }
}
