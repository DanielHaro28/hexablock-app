import 'dart:convert';

import 'package:hexa_application/hexa_application.dart';

import '../mappers/level_mapper.dart';
import 'stores/level_storage.dart';

/// Levels of a variant (ARQ-03 §4, ARQ-04 §5, D-202): bundled levels from
/// [BundledLevelSource] and downloaded levels from [DownloadedLevelStorage],
/// decoded and validated with [LevelMapper] (SEC-MOB-06).
final class LocalLevelRepository implements ILevelRepository {
  /// Creates a level repository over [_downloaded] and [_bundled].
  const LocalLevelRepository(
    this._downloaded,
    this._bundled,
    this._clock,
    this._mapper,
  );

  final DownloadedLevelStorage _downloaded;
  final BundledLevelSource _bundled;
  final IClock _clock;
  final LevelMapper _mapper;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) async {
    final rawLevels = await _bundled.readBundledJson(game.gameId);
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
  Future<List<LevelDefinition>> downloaded(GameKey game) async {
    final rows = await _downloaded.readDownloaded(game.gameId, [
      game.topologyId,
      LevelDefinition.anyTopology,
    ]);
    return List.unmodifiable(rows.map(_toLevel).nonNulls);
  }

  @override
  Future<String?> cursor(GameKey game) =>
      _downloaded.readCursor(game.gameId, game.topologyId);

  @override
  Future<void> store(
    GameKey game,
    List<LevelDefinition> levels, {
    required String cursor,
  }) async {
    for (final level in levels) {
      if (!level.isFor(game)) {
        throw ArgumentError.value(level.id, 'levels', 'not of the key');
      }
    }
    final now = _clock.now().toUtc().millisecondsSinceEpoch;
    await _downloaded.storeLevelsAndCursor(game.gameId, game.topologyId, [
      for (final level in levels)
        (
          id: level.id,
          gameId: level.gameId,
          topology: level.topology,
          order: level.order,
          version: level.version,
          json: jsonEncode(_mapper.toJson(level)),
          downloadedAtMs: now,
        ),
    ], cursor);
  }

  LevelDefinition? _toLevel(StoredDownloadedLevel row) {
    try {
      final level = switch (jsonDecode(row.json)) {
        final Map<String, Object?> json => _mapper.fromJson(json),
        _ => null,
      };
      // Stored columns must match the JSON payload (SEC-MOB-06).
      return level != null &&
              level.id == row.id &&
              level.gameId == row.gameId &&
              level.topology == row.topology &&
              level.order == row.order &&
              level.version == row.version
          ? level
          : null;
    } on FormatException {
      return null;
    }
  }
}
