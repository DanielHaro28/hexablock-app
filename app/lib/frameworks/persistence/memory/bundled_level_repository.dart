import 'package:hexa_application/hexa_application.dart';

import '../../../adapters/mappers/level_mapper.dart';
import '../../../adapters/repositories/stores/level_storage.dart';

/// The levels while the app does not save (RN-COM-114): the ones of the app,
/// plus what is downloaded in this run.
final class BundledLevelRepository implements ILevelRepository {
  /// Reads the levels of the app with [_source] and decodes them with
  /// [_mapper].
  BundledLevelRepository(this._source, this._mapper);

  final BundledLevelSource _source;
  final LevelMapper _mapper;
  final _downloaded = <GameKey, List<LevelDefinition>>{};
  final _cursors = <GameKey, String>{};

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    final rawLevels = await _source.readBundledJson(game.gameId);
    final levels = <LevelDefinition>[];
    for (final raw in rawLevels) {
      final level = _mapper.fromJson(raw);
      if (level.gameId != game.gameId) {
        throw const FormatException('a level in the folder of another game');
      }
      if (level.isFor(game)) levels.add(level);
    }
    return List.unmodifiable(levels);
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async =>
      _downloaded[game] ?? const [];

  @override
  Future<String?> cursor(GameKey game) async => _cursors[game];

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {
    final byId = {
      for (final level in [...?_downloaded[game], ...levels]) level.id: level,
    };
    _downloaded[game] = List.unmodifiable(byId.values);
    _cursors[game] = cursor;
  }
}
