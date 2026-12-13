import 'game_keys.dart';
import 'level.dart';
import 'ports/level_repository.dart';

/// Reads the bundled and downloaded levels of a game once and joins them in
/// selection order (RN-COM-72).
final class LevelCatalog {
  /// Reads from [_levels].
  const LevelCatalog(this._levels);

  final ILevelRepository _levels;

  /// One level per id, ordered by `order` then `id`, keeping the higher
  /// version when an id exists in both sources (RN-COM-72).
  Future<List<LevelDefinition>> load(GameKey game) async =>
      joinLevels(await _levels.bundled(game), await _levels.downloaded(game));
}
