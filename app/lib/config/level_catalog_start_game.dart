import 'package:hexa_application/hexa_application.dart';
import 'package:hexa_engine/hexa_engine.dart';

/// Builds the family of a level-based variant from the levels just read,
/// one per id (`joinLevels`, RN-COM-72).
typedef FamilyOfLevels<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
> = VariantFamily<C, TCell, TMove, TState> Function(
  List<LevelDefinition> levels,
);

/// Starts a game of a level-based variant with a family built from the
/// levels its repository has now (D-188, option A).
///
/// Each start reads the levels of the game once and hands that same list to
/// [StartGameUseCase], which checks the chosen level (D-167), and to the
/// family, whose catalog is built from it (D-125). So the level the player
/// chose is the one that is played, even if a download added it or changed
/// its version after the app started (LVL-01). Neither the engine nor the
/// use cases change: this is how the composition root wires them.
final class LevelCatalogStartGame<
  C extends Coord,
  TCell extends Object,
  TMove,
  TState extends GameState<C, TCell>
>
    implements ICommandService<StartOptions, GameSnapshot<C, TState>> {
  /// Starts games saved in [_savedGames] under [_owner] (D-243), with a
  /// family built by [_familyOf] from the levels of [_levels], installed into
  /// [_session].
  const LevelCatalogStartGame(
    this._levels,
    this._savedGames,
    this._owner,
    this._session,
    this._familyOf,
  );

  final ILevelRepository _levels;
  final ISavedGameRepository<TState> _savedGames;
  final GameOwner _owner;
  final ActiveGameSession<C, TCell, TMove, TState> _session;
  final FamilyOfLevels<C, TCell, TMove, TState> _familyOf;

  @override
  Future<Either<AppFailure, GameSnapshot<C, TState>>> execute(
    StartOptions command,
  ) async {
    final read = _ReadLevels(
      _levels,
      await _levels.bundled(_owner.game),
      await _levels.downloaded(_owner.game),
    );
    return StartGameUseCase(
      _familyOf(read.all),
      _savedGames,
      _owner,
      _session,
      levels: read,
    ).execute(command);
  }
}

/// The levels read at the start of a game, so the check of the chosen level
/// and the family's catalog see the same ones. They were read for the key
/// of this game, so it gives them back for any key. A download goes on to
/// the repository they were read from (LVL-01).
final class _ReadLevels implements ILevelRepository {
  _ReadLevels(this._repository, this._bundled, this._downloaded);

  final ILevelRepository _repository;
  final List<LevelDefinition> _bundled;
  final List<LevelDefinition> _downloaded;

  /// One level per id, the one the level selection shows (RN-COM-72).
  List<LevelDefinition> get all => joinLevels(_bundled, _downloaded);

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async => _bundled;

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async => _downloaded;

  @override
  Future<String?> cursor(GameKey game) => _repository.cursor(game);

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) => _repository.store(game, levels, cursor: cursor);
}
