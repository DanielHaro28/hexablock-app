import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/mappers/level_mapper.dart';

/// The levels bundled in the app, read from `assets/levels/<gameId>/`
/// (ARQ-03 §4, D-53, D-156).
///
/// It gives the levels of the cell shape of the key and the ones of
/// topology `any` (RN-COM-75), each checked against the contract by
/// [LevelMapper] (SEC-MOB-06). A bundled level that does not follow the
/// contract is a broken build, not a player's problem, so its
/// [FormatException] goes up to `ExceptionAspect`; the CI checks the files
/// first (`levelcheck.py`, D-19).
///
/// Until the Drift tables of LVL-01 (2/4), it keeps the downloaded levels
/// and the cursor of each game in memory, for as long as the app runs.
final class AssetLevelRepository implements ILevelRepository {
  /// The levels of [_bundle], read with [_mapper].
  AssetLevelRepository(this._bundle, [this._mapper = const LevelMapper()]);

  /// The folder of the levels of every game.
  static const folder = 'assets/levels';

  final AssetBundle _bundle;
  final LevelMapper _mapper;
  final _downloaded = <String, LevelDefinition>{};
  final _cursors = <GameKey, String>{};

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    final prefix = '$folder/${game.gameId}/';
    final levels = <LevelDefinition>[];
    for (final path in manifest.listAssets()) {
      if (!path.startsWith(prefix) || !path.endsWith('.json')) continue;
      final level = _mapper.fromJson(await _json(path));
      if (level.gameId != game.gameId) {
        throw const FormatException('a level in the folder of another game');
      }
      if (_isOf(level, game)) levels.add(level);
    }
    return List.unmodifiable(levels);
  }

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) async =>
      List.unmodifiable(
        _downloaded.values.where((level) => _isOf(level, game)),
      );

  @override
  Future<String?> cursor(GameKey game) async => _cursors[game];

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {
    for (final level in levels) {
      _downloaded[level.id] = level;
    }
    _cursors[game] = cursor;
  }

  /// Whether [level] is of the game and cell shape of [game], or of any
  /// shape (RN-COM-75).
  static bool _isOf(LevelDefinition level, GameKey game) =>
      level.gameId == game.gameId &&
      (level.topology == game.topologyId ||
          level.topology == LevelDefinition.anyTopology);

  Future<Map<String, Object?>> _json(String path) async =>
      switch (jsonDecode(await _bundle.loadString(path))) {
        final Map<String, Object?> json => json,
        _ => throw FormatException('expected a JSON object', path),
      };
}
