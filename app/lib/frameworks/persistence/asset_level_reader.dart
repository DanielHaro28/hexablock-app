import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/mappers/level_mapper.dart';

/// Reads the levels bundled in the app from `assets/levels/<gameId>/`
/// (ARQ-03 §4, D-53, D-156), for `DriftLevelRepository` (D-202).
///
/// It gives the levels of the cell shape of the key and the ones of
/// topology `any` (RN-COM-75), each checked against the contract by
/// [LevelMapper] (SEC-MOB-06). A bundled level that does not follow the
/// contract is a broken build, not a player's problem, so its
/// [FormatException] goes up to `ExceptionAspect`; the CI checks the files
/// first (`levelcheck.py`, D-19).
final class AssetLevelReader {
  /// The levels of [_bundle], read with [_mapper].
  AssetLevelReader(this._bundle, [this._mapper = const LevelMapper()]);

  /// The folder of the levels of every game.
  static const folder = 'assets/levels';

  final AssetBundle _bundle;
  final LevelMapper _mapper;

  /// The levels of [game] bundled in the app.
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
      if (level.isFor(game)) levels.add(level);
    }
    return List.unmodifiable(levels);
  }

  Future<Map<String, Object?>> _json(String path) async =>
      switch (jsonDecode(await _bundle.loadString(path))) {
        final Map<String, Object?> json => json,
        _ => throw FormatException('expected a JSON object', path),
      };
}
