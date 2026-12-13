import 'package:drift/drift.dart';

import '../../adapters/repositories/stores/level_storage.dart';
import 'app_database.dart';
import 'drift_error.dart';

/// Thin Drift driver implementing [DownloadedLevelStorage] without domain rules
/// (ARQ-04 §5).
final class DriftDownloadedLevelStorage implements DownloadedLevelStorage {
  /// Creates a Drift driver backed by [_db].
  const DriftDownloadedLevelStorage(this._db);

  final AppDatabase _db;

  @override
  Future<List<StoredDownloadedLevel>> readDownloaded(
    String gameId,
    List<String> topologies,
  ) => runDrift(() async {
    final levels = _db.downloadedLevels;
    final rows =
        await (_db.select(levels)
              ..where(
                (row) =>
                    row.gameId.equals(gameId) & row.topology.isIn(topologies),
              )
              ..orderBy([
                (row) => OrderingTerm(expression: row.order),
                (row) => OrderingTerm(expression: row.id),
              ]))
            .get();
    return [
      for (final row in rows)
        (
          id: row.id,
          gameId: row.gameId,
          topology: row.topology,
          order: row.order,
          version: row.version,
          json: row.json,
          downloadedAtMs: row.downloadedAt,
        ),
    ];
  });

  @override
  Future<String?> readCursor(String gameId, String topology) =>
      runDrift(() async {
        final row =
            await (_db.select(_db.levelSyncCursors)..where(
                  (row) =>
                      row.gameId.equals(gameId) & row.topology.equals(topology),
                ))
                .getSingleOrNull();
        return row?.cursor;
      });

  @override
  Future<void> storeLevelsAndCursor(
    String gameId,
    String topology,
    List<StoredDownloadedLevel> levels,
    String cursor,
  ) => runDrift(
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
                json: level.json,
                downloadedAt: level.downloadedAtMs,
              ),
            );
      }
      await _db
          .into(_db.levelSyncCursors)
          .insertOnConflictUpdate(
            LevelSyncCursorsCompanion.insert(
              gameId: gameId,
              topology: topology,
              cursor: cursor,
            ),
          );
    }),
  );
}
