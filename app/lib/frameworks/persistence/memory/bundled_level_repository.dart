import 'package:hexa_application/hexa_application.dart';

import '../asset_level_reader.dart';

/// The levels while the app does not save (RN-COM-114): the ones of the app,
/// plus what is downloaded in this run.
final class BundledLevelRepository implements ILevelRepository {
  /// Reads the levels of the app with [_assets].
  BundledLevelRepository(this._assets);

  final AssetLevelReader _assets;
  final _downloaded = <GameKey, List<LevelDefinition>>{};
  final _cursors = <GameKey, String>{};

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) => _assets.bundled(game);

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
