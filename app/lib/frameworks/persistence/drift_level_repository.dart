import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:hexa_application/hexa_application.dart';

import '../../adapters/mappers/level_mapper.dart';
import 'app_database.dart';
import 'asset_level_reader.dart';
import 'drift_error.dart';

/// The levels of a variant (ARQ-03 §4, ARQ-04 §5, D-202): the ones bundled
/// in the app, read by [AssetLevelReader], and the ones downloaded before,
/// kept in Drift with the cursor of each game and topology (LVL-01, D-48,
/// D-201).
///
/// A downloaded level is kept as the JSON of the contract, written and read
/// back by [LevelMapper], by game and id. A row that no longer reads as a
/// level of the contract, or whose columns do not say what its JSON says,
/// is skipped when reading: a broken downloaded level is ignored and the
/// other levels, the bundled ones included, stay playable (SEC-MOB-06).
/// Any other storage error is a [PersistenceException] (D-39).
final class DriftLevelRepository implements ILevelRepository {
  /// The levels of [_assets] and of [_db], dated by [_clock] when stored
  /// and read with [_mapper], the same one as [_assets].
  DriftLevelRepository(this._db, this._assets, this._clock, this._mapper);

  final AppDatabase _db;
  final AssetLevelReader _assets;
  final IClock _clock;
  final LevelMapper _mapper;

  @override
  Future<List<LevelDefinition>> bundled(GameKey game) => _assets.bundled(game);

  @override
  Future<List<LevelDefinition>> downloaded(GameKey game) => runDrift(() async {
    final levels = _db.downloadedLevels;
    final rows =
        await (_db.select(levels)
              ..where(
                (row) =>
                    row.gameId.equals(game.gameId) &
                    row.topology.isIn([
                      game.topologyId,
                      LevelDefinition.anyTopology,
                    ]),
              )
              ..orderBy([
                (row) => OrderingTerm(expression: row.order),
                (row) => OrderingTerm(expression: row.id),
              ]))
            .get();
    return List.unmodifiable(rows.map(_toLevel).nonNulls);
  });

  @override
  Future<String?> cursor(GameKey game) => runDrift(() async {
    final row =
        await (_db.select(_db.levelSyncCursors)..where(
              (row) =>
                  row.gameId.equals(game.gameId) &
                  row.topology.equals(game.topologyId),
            ))
            .getSingleOrNull();
    return row?.cursor;
  });

  /// Throws an [ArgumentError], and keeps nothing, if one of [levels] is not
  /// a level of [game] (RN-COM-75): the use case keeps only those, so that
  /// is a programming error.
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
    await runDrift(
      () => _db.transaction(() async {
        for (final level in levels) {
          await _db
              .into(_db.downloadedLevels)
              .insertOnConflictUpdate(
                DownloadedLevelsCompanion.insert(
                  id: level.id,
                  gameId: level.gameId,
                  topology: level.topology,
                  order: level.order,
                  version: level.version,
                  json: jsonEncode(_mapper.toJson(level)),
                  downloadedAt: now,
                ),
              );
        }
        await _db
            .into(_db.levelSyncCursors)
            .insertOnConflictUpdate(
              LevelSyncCursorsCompanion.insert(
                gameId: game.gameId,
                topology: game.topologyId,
                cursor: cursor,
              ),
            );
      }),
    );
  }

  /// The level kept in [row], or `null` if the row is broken.
  LevelDefinition? _toLevel(DownloadedLevelRow row) {
    try {
      final level = switch (jsonDecode(row.json)) {
        final Map<String, Object?> json => _mapper.fromJson(json),
        _ => null,
      };
      // The columns the query filters and sorts by say the same as the
      // JSON, which `joinLevels` reads, or the row is broken.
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
